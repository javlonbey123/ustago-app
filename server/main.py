"""UstaGo server (sinov rejimi).

DIQQAT: telefon raqami hali SMS bilan tekshirilmaydi. Haqiqiy
foydalanuvchilarga ochishdan oldin SMS tasdiqlash qo'shilishi shart.
"""
import hashlib
import hmac
import os
import secrets
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
from typing import Literal

from fastapi import Depends, FastAPI, Header, HTTPException
from pydantic import BaseModel, Field, field_validator, model_validator
from sqlalchemy import select, update

from db import Base, Order, Session, Setting, User, engine, now

SERVICES = {"Elektrik", "Santexnik", "Konditsioner", "Texnika", "Mebel",
            "Ta’mirlash", "Bo‘yoqchi", "Qulf ustasi", "Boshqa"}
# Usta buyurtmani qaysi holatdan qaysiga o'tkaza oladi
NEXT = {"qabul_qilindi": "jarayonda", "jarayonda": "bajarildi"}
FREE_DAYS = 30
DEFAULT_PERCENT = 5  # admin o'zgartira oladi
TASHKENT = timezone(timedelta(hours=5))


def aware(value: datetime) -> datetime:
    # SQLite vaqt mintaqasini saqlamaydi; hamma vaqt UTC'da yoziladi.
    return value if value.tzinfo else value.replace(tzinfo=timezone.utc)


def free_until(user: User) -> datetime | None:
    if user.approved_at is None:
        return None
    return aware(user.approved_at) + timedelta(days=FREE_DAYS)


def percent(s) -> int:
    row = s.get(Setting, "commission_percent")
    return row.value if row else DEFAULT_PERCENT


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
    # Pul ustaga to'g'ridan-to'g'ri beriladi, ilova uni yechmaydi.
    payment: Literal["naqd", "karta"] = "naqd"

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


class Done(BaseModel):
    amount: int = Field(ge=1000, le=1_000_000_000)


def order_out(o: Order, s, viewer: User) -> dict:
    out = {"id": o.id, "service": o.service, "problem": o.problem,
           "status": o.status, "payment": o.payment, "created_at": o.created_at.isoformat()}
    # Manzil va telefon faqat egasiga va buyurtmani olgan ustaga ko'rinadi.
    if viewer.id in (o.client_id, o.master_id):
        other_id = o.master_id if viewer.id == o.client_id else o.client_id
        other = s.get(User, other_id) if other_id else None
        out.update(amount=o.amount, address=o.address, latitude=o.latitude,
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


@app.post("/orders/{order_id}/confirm")
def confirm(order_id: int, data: Done, user: User = Depends(current_user),
            s=Depends(session)):
    """Mijoz ustaga qancha to'laganini bir marta tasdiqlaydi."""
    order = s.get(Order, order_id)
    if order is None or order.client_id != user.id:
        raise HTTPException(404, "Buyurtma topilmadi")
    changed = s.execute(update(Order).where(
        Order.id == order_id, Order.status == "bajarildi",
        Order.client_amount.is_(None)).values(client_amount=data.amount))
    s.commit()
    if changed.rowcount != 1:
        raise HTTPException(409, "Tasdiqlab bo'lmaydi")
    s.refresh(order)
    return {"match": order.client_amount == order.amount}


@app.get("/admin/disputes", dependencies=[Depends(admin)])
def disputes(s=Depends(session)):
    """Usta va mijoz aytgan summa farq qiladigan buyurtmalar."""
    rows = s.scalars(select(Order).where(
        Order.client_amount.is_not(None),
        Order.client_amount != Order.amount))
    return [{"order_id": o.id, "master_id": o.master_id,
             "master_amount": o.amount, "client_amount": o.client_amount}
            for o in rows]


@app.post("/admin/users/{user_id}/topup/{value}",
          dependencies=[Depends(admin)])
def topup(user_id: int, value: int, s=Depends(session)):
    if not 1000 <= value <= 100_000_000:
        raise HTTPException(422, "Summa noto'g'ri")
    changed = s.execute(update(User).where(User.id == user_id)
                        .values(balance=User.balance + value))
    s.commit()
    if changed.rowcount != 1:
        raise HTTPException(404, "Topilmadi")
    return {"balance": s.get(User, user_id).balance}


@app.get("/me/earnings")
def earnings(user: User = Depends(approved_master), s=Depends(session)):
    """Bugungi (Toshkent vaqti) va umumiy hisob."""
    rows = s.scalars(select(Order).where(
        Order.master_id == user.id, Order.status == "bajarildi")).all()
    today = now().astimezone(TASHKENT).date()

    def total(items):
        return {"orders": len(items),
                "amount": sum(o.amount or 0 for o in items),
                "commission": sum(o.commission or 0 for o in items)}

    until = free_until(user)
    return {"today": total([
        o for o in rows
        if aware(o.done_at).astimezone(TASHKENT).date() == today]),
        "all": total(rows), "percent": percent(s),
        "balance": user.balance,
        "free_until": until and until.isoformat()}


@app.put("/admin/commission/{value}", dependencies=[Depends(admin)])
def set_commission(value: int, s=Depends(session)):
    if not 0 <= value <= 30:
        raise HTTPException(422, "Foiz 0 dan 30 gacha bo'lsin")
    s.merge(Setting(key="commission_percent", value=value))
    s.commit()
    return {"percent": value}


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
    until = free_until(user)
    free = until is not None and now() < until
    if not free and user.balance <= 0:
        raise HTTPException(402, "Balansni to'ldiring")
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
def advance(order_id: int, data: Done | None = None,
            user: User = Depends(approved_master), s=Depends(session)):
    order = s.get(Order, order_id)
    if order is None or order.master_id != user.id:
        raise HTTPException(404, "Buyurtma topilmadi")
    old = order.status
    if old not in NEXT:
        raise HTTPException(409, "Holatni o'zgartirib bo'lmaydi")
    values = {"status": NEXT[old]}
    if NEXT[old] == "bajarildi":
        if data is None:
            raise HTTPException(422, "Ish narxini kiriting")
        until = free_until(user)
        free = until is not None and now() < until
        values.update(
            amount=data.amount, done_at=now(),
            commission=0 if free else data.amount * percent(s) // 100)
    changed = s.execute(update(Order).where(
        Order.id == order_id, Order.status == old).values(**values))
    if changed.rowcount == 1 and values.get("commission"):
        s.execute(update(User).where(User.id == user.id)
                  .values(balance=User.balance - values["commission"]))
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
    if action == "approve" and user.approved_at is None:
        user.approved_at = now()
    s.commit()
    return {"ok": True}
