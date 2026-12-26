"""Ma'lumotlar bazasi jadvallari."""
import os
from datetime import datetime, timezone

from sqlalchemy import DateTime, ForeignKey, create_engine
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, sessionmaker
from sqlalchemy.pool import StaticPool


def _url() -> str:
    url = os.getenv("DATABASE_URL", "sqlite:///ustago.db")
    # Hostinglar postgres:// beradi, SQLAlchemy uchun drayver nomi kerak.
    for prefix in ("postgres://", "postgresql://"):
        if url.startswith(prefix):
            return "postgresql+psycopg://" + url[len(prefix):]
    return url


def make_engine(url: str | None = None):
    url = url or _url()
    if url == "sqlite://":  # sinov uchun xotiradagi baza
        return create_engine(url, poolclass=StaticPool,
                             connect_args={"check_same_thread": False})
    return create_engine(url, pool_pre_ping=True)


engine = make_engine()
Session = sessionmaker(engine, expire_on_commit=False)


def now() -> datetime:
    return datetime.now(timezone.utc)


class Base(DeclarativeBase):
    pass


class User(Base):
    __tablename__ = "users"
    id: Mapped[int] = mapped_column(primary_key=True)
    token_hash: Mapped[str] = mapped_column(unique=True)
    name: Mapped[str]
    phone: Mapped[str]
    blocked: Mapped[bool] = mapped_column(default=False)
    # Usta ma'lumotlari (mijozda bo'sh)
    service: Mapped[str | None]
    district: Mapped[str | None]
    experience: Mapped[int | None]
    price_from: Mapped[int | None]
    price_to: Mapped[int | None]
    approved: Mapped[bool] = mapped_column(default=False)
    # Komissiya shu balansdan yechiladi (so'm)
    balance: Mapped[int] = mapped_column(default=0)
    # Birinchi tasdiqlangan vaqt: bepul oy shundan hisoblanadi
    approved_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True))


class Order(Base):
    __tablename__ = "orders"
    id: Mapped[int] = mapped_column(primary_key=True)
    client_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    master_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"),
                                                  index=True)
    service: Mapped[str] = mapped_column(index=True)
    problem: Mapped[str]
    address: Mapped[str]
    latitude: Mapped[float | None]
    longitude: Mapped[float | None]
    status: Mapped[str] = mapped_column(default="yangi", index=True)
    payment: Mapped[str] = mapped_column(default="naqd")
    amount: Mapped[int | None]
    commission: Mapped[int | None]
    client_amount: Mapped[int | None]  # mijoz aytgan summa
    done_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=now)


class Setting(Base):
    __tablename__ = "settings"
    key: Mapped[str] = mapped_column(primary_key=True)
    value: Mapped[int]
