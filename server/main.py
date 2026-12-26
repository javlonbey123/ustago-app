"""UstaGo server (sinov rejimi).

DIQQAT: telefon raqami hali SMS bilan tekshirilmaydi. Haqiqiy
foydalanuvchilarga ochishdan oldin SMS tasdiqlash qo'shilishi shart.
"""
import hashlib
import hmac
import os
import secrets
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, Header, HTTPException
from pydantic import BaseModel, Field, field_validator, model_validator
from sqlalchemy import select, update

from db import Base, Order, Session, User, engine

SERVICES = {"Elektrik", "Santexnik", "Konditsioner", "Texnika", "Mebel",
            "Ta’mirlash", "Bo‘yoqchi", "Qulf ustasi", "Boshqa"}
# Usta buyurtmani qaysi holatdan qaysiga o'tkaza oladi
NEXT = {"qabul_qilindi": "jarayonda", "jarayonda": "bajarildi"}


@asynccontextmanager
async def lifespan(_):
    Base.metadata.create_all(engine)
    yield


app = FastAPI(title="UstaGo", lifespan=lifespan)


def session():
    with Session() as s:
        yield s


def digest(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def current_user(authorization: str = Header(""), s=Depends(session)) -> User:
    token = authorization.removeprefix("Bearer ").strip()
    user = s.scalar(select(User).where(User.token_hash == digest(token)))
    if not token or user is None:
        raise HTTPException(401, "Qaytadan ro'yxatdan o'ting")
    if user.blocked:
        raise HTTPException(403, "Hisobingiz bloklangan")
    return user


def approved_master(user: User = Depends(current_user)) -> User:
    if not user.service or not user.approved:
        raise HTTPException(403, "Usta hisobi tasdiqlanmagan")
    return user


def admin(x_admin_token: str = Header("")):
    expected = os.getenv("ADMIN_TOKEN", "")
    if len(expected) < 16 or not hmac.compare_digest(
            x_admin_token.encode(), expected.encode()):
        raise HTTPException(403, "Ruxsat yo'q")


class UserIn(BaseModel):
    name: str = Field(min_length=3, max_length=80)
    phone: str = Field(pattern=r"^\+998\d{9}$")


class MasterIn(BaseModel):
    service: str
    district: str = Field(min_length=3, max_length=40)
    experience: int = Field(ge=0, le=60)
    price_from: int = Field(ge=1000, le=1_000_000_000)
    price_to: int = Field(ge=1000, le=1_000_000_000)

    @model_validator(mode="after")
    def range_ok(self):
        if self.price_to < self.price_from:
            raise ValueError("Yuqori narx past narxdan kichik")
        return self

    @field_validator("service")
    @classmethod
    def known(cls, v):
        if v not in SERVICES:
            raise ValueError("Bunday xizmat yo'q")
        return v


class OrderIn(BaseModel):
    service: str
    problem: str = Field(min_length=5, max_length=1000)
    address: str = Field("", max_length=300)
    latitude: float | None = Field(None, ge=-90, le=90)
    longitude: float | None = Field(None, ge=-180, le=180)

    @field_validator("service")
    @classmethod
    def known(cls, v):
        return MasterIn.known(v)

    @model_validator(mode="after")
    def place(self):
        located = self.latitude is not None and self.longitude is not None
        if not located and len(self.address.strip()) < 5:
            raise ValueError("Manzil yoki joylashuv kerak")
        return self


def order_out(o: Order, s, viewer: User) -> dict:
    out = {"id": o.id, "service": o.service, "problem": o.problem,
           "status": o.status, "created_at": o.created_at.isoformat()}
    # Manzil va telefon faqat egasiga va buyurtmani olgan ustaga ko'rinadi.
    if viewer.id in (o.client_id, o.master_id):
        other_id = o.master_id if viewer.id == o.client_id else o.client_id
        other = s.get(User, other_id) if other_id else None
        out.update(address=o.address, latitude=o.latitude,
                   longitude=o.longitude,
                   contact=other and {"name": other.name,
                                      "phone": other.phone})
    return out


@app.get("/health")
def health():
    return {"ok": True}


@app.post("/users", status_code=201)
def register(data: UserIn, s=Depends(session)):
    token = secrets.token_urlsafe(32)
    user = User(token_hash=digest(token), name=data.name, phone=data.phone)
    s.add(user)
    s.commit()
    return {"id": user.id, "token": token}


@app.get("/me")
def me(user: User = Depends(current_user)):
    return {"id": user.id, "name": user.name, "phone": user.phone,
            "service": user.service, "district": user.district,
            "experience": user.experience, "price_from": user.price_from,
            "price_to": user.price_to, "approved": user.approved}


@app.put("/me/master")
def become_master(data: MasterIn, user: User = Depends(current_user),
                  s=Depends(session)):
    row = s.get(User, user.id)
    # Ma'lumot o'zgarsa, admin qayta tekshiradi.
    row.price_from, row.price_to = data.price_from, data.price_to
    s.commit()
    if (row.service, row.district, row.experience) != (
            data.service, data.district, data.experience):
        row.service, row.district = data.service, data.district
        row.experience, row.approved = data.experience, False
        s.commit()
    return {"approved": row.approved}


@app.post("/orders", status_code=201)
def create_order(data: OrderIn, user: User = Depends(current_user),
                 s=Depends(session)):
    order = Order(client_id=user.id, **data.model_dump())
    s.add(order)
    s.commit()
    return order_out(order, s, user)


@app.get("/orders")
def my_orders(user: User = Depends(current_user), s=Depends(session)):
    rows = s.scalars(select(Order).where(
        (Order.client_id == user.id) | (Order.master_id == user.id))
        .order_by(Order.id.desc()).limit(100))
    return [order_out(o, s, user) for o in rows]


@app.get("/orders/new")
def new_orders(user: User = Depends(approved_master), s=Depends(session)):
    rows = s.scalars(select(Order).where(
        Order.status == "yangi", Order.service == user.service,
        Order.client_id != user.id).order_by(Order.id.desc()).limit(50))
    return [order_out(o, s, user) for o in rows]


@app.post("/orders/{order_id}/accept")
def accept(order_id: int, user: User = Depends(approved_master),
           s=Depends(session)):
    # Bitta UPDATE: ikki usta bir vaqtda bossa, faqat bittasi oladi.
    taken = s.execute(update(Order).where(
        Order.id == order_id, Order.status == "yangi",
        Order.master_id.is_(None), Order.service == user.service,
        Order.client_id != user.id)
        .values(master_id=user.id, status="qabul_qilindi"))
    s.commit()
    if taken.rowcount != 1:
        raise HTTPException(409, "Buyurtma band")
    return order_out(s.get(Order, order_id), s, user)


@app.post("/orders/{order_id}/advance")
def advance(order_id: int, user: User = Depends(approved_master),
            s=Depends(session)):
    order = s.get(Order, order_id)
    if order is None or order.master_id != user.id:
        raise HTTPException(404, "Buyurtma topilmadi")
    old = order.status
    if old not in NEXT:
        raise HTTPException(409, "Holatni o'zgartirib bo'lmaydi")
    changed = s.execute(update(Order).where(
        Order.id == order_id, Order.status == old).values(status=NEXT[old]))
    s.commit()
    if changed.rowcount != 1:
        raise HTTPException(409, "Holat allaqachon o'zgargan")
    s.refresh(order)
    return order_out(order, s, user)


@app.post("/orders/{order_id}/cancel")
def cancel(order_id: int, user: User = Depends(current_user),
           s=Depends(session)):
    order = s.get(Order, order_id)
    if order is None or order.client_id != user.id:
        raise HTTPException(404, "Buyurtma topilmadi")
    changed = s.execute(update(Order).where(
        Order.id == order_id,
        Order.status.in_(["yangi", "qabul_qilindi", "jarayonda"]))
        .values(status="bekor_qilindi"))
    s.commit()
    if changed.rowcount != 1:
        raise HTTPException(409, "Bekor qilib bo'lmaydi")
    s.refresh(order)
    return order_out(order, s, user)


@app.get("/admin/masters", dependencies=[Depends(admin)])
def masters(s=Depends(session)):
    rows = s.scalars(select(User).where(User.service.is_not(None)))
    return [{"id": u.id, "name": u.name, "phone": u.phone,
             "service": u.service, "district": u.district,
             "approved": u.approved, "blocked": u.blocked} for u in rows]


@app.post("/admin/users/{user_id}/{action}", dependencies=[Depends(admin)])
def moderate(user_id: int, action: str, s=Depends(session)):
    changes = {"approve": ("approved", True), "reject": ("approved", False),
               "block": ("blocked", True), "unblock": ("blocked", False)}
    user = s.get(User, user_id)
    if user is None or action not in changes:
        raise HTTPException(404, "Topilmadi")
    setattr(user, *changes[action])
    s.commit()
    return {"ok": True}
