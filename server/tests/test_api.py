import os
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import timedelta

sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
os.environ.setdefault("DATABASE_URL", "sqlite://")
os.environ["ADMIN_TOKEN"] = "sinov-admin-token-123456"

import pytest
from fastapi.testclient import TestClient

from db import Base, Session, User, engine, now
from main import app

ADMIN = {"X-Admin-Token": os.environ["ADMIN_TOKEN"]}
ORDER = {"service": "Elektrik", "problem": "Rozetka ishlamayapti",
         "address": "Chilonzor 9, 12-uy"}


@pytest.fixture
def api():
    Base.metadata.drop_all(engine)
    with TestClient(app) as client:
        yield client


def user(api, name="Ali Valiyev"):
    r = api.post("/users", json={"name": name, "phone": "+998901234567"})
    assert r.status_code == 201
    body = r.json()
    return body["id"], {"Authorization": f"Bearer {body['token']}"}


def master(api, approve=True):
    uid, auth = user(api, "Aziz Karimov")
    api.put("/me/master", headers=auth, json={
        "service": "Elektrik", "district": "Chilonzor", "experience": 7,
        "price_from": 50000, "price_to": 150000})
    if approve:
        api.post(f"/admin/users/{uid}/approve", headers=ADMIN)
    return uid, auth


def test_full_order_flow(api):
    _, client = user(api)
    _, usta = master(api)
    oid = api.post("/orders", headers=client, json=ORDER).json()["id"]
    seen = api.get("/orders/new", headers=usta).json()
    assert seen[0]["id"] == oid and "address" not in seen[0]
    got = api.post(f"/orders/{oid}/accept", headers=usta).json()
    assert got["contact"]["phone"] and got["address"]
    url = f"/orders/{oid}/advance"
    assert api.post(url, headers=usta).json()["status"] == "jarayonda"
    assert api.post(url, headers=usta).status_code == 422  # narx yo'q
    done = api.post(url, headers=usta, json={"amount": 100000}).json()
    assert done["status"] == "bajarildi"
    assert api.post(f"/orders/{oid}/cancel", headers=client).status_code == 409


def test_unapproved_master_sees_nothing(api):
    _, usta = master(api, approve=False)
    assert api.get("/orders/new", headers=usta).status_code == 403


def test_only_one_master_gets_order(api):
    _, client = user(api)
    masters = [master(api)[1] for _ in range(2)]
    oid = api.post("/orders", headers=client, json=ORDER).json()["id"]
    codes = [api.post(f"/orders/{oid}/accept", headers=m).status_code
             for m in masters]
    assert codes == [200, 409]


@pytest.mark.skipif(os.environ["DATABASE_URL"] == "sqlite://",
                    reason="bir vaqtda bosish faqat PostgreSQL'da sinaladi")
def test_simultaneous_accept(api):
    _, client = user(api)
    masters = [master(api)[1] for _ in range(8)]
    for _ in range(5):
        oid = api.post("/orders", headers=client, json=ORDER).json()["id"]
        with ThreadPoolExecutor(8) as pool:
            codes = list(pool.map(lambda m: api.post(
                f"/orders/{oid}/accept", headers=m).status_code, masters))
        assert sorted(codes) == [200] + [409] * 7


def test_strangers_and_bad_input_are_rejected(api):
    _, client = user(api)
    _, other = user(api, "Vali Aliyev")
    oid = api.post("/orders", headers=client, json=ORDER).json()["id"]
    assert api.post(f"/orders/{oid}/cancel", headers=other).status_code == 404
    assert api.get("/orders", headers=other).json() == []
    assert api.get("/orders").status_code == 401
    assert api.get("/admin/masters").status_code == 403
    bad = {**ORDER, "address": ""}
    assert api.post("/orders", headers=client, json=bad).status_code == 422


def finish(api, client, usta, amount):
    oid = api.post("/orders", headers=client,
                   json={**ORDER, "payment": "karta"}).json()["id"]
    api.post(f"/orders/{oid}/accept", headers=usta)
    api.post(f"/orders/{oid}/advance", headers=usta)
    api.post(f"/orders/{oid}/advance", headers=usta, json={"amount": amount})


def test_first_month_free_then_commission(api):
    _, client = user(api)
    uid, usta = master(api)
    finish(api, client, usta, 200000)
    assert api.get("/me/earnings", headers=usta).json()["today"] == {
        "orders": 1, "amount": 200000, "commission": 0}
    with Session() as s:  # bepul oy tugagan deb faraz qilamiz
        s.get(User, uid).approved_at = now() - timedelta(days=31)
        s.commit()
    # qayta tasdiqlash bepul oyni yangilamaydi
    api.post(f"/admin/users/{uid}/approve", headers=ADMIN)
    oid = api.post("/orders", headers=client, json=ORDER).json()["id"]
    assert api.post(f"/orders/{oid}/accept", headers=usta).status_code == 402
    api.post(f"/admin/users/{uid}/topup/20000", headers=ADMIN)
    finish(api, client, usta, 100000)
    assert api.get("/me/earnings", headers=usta).json()["all"] == {
        "orders": 2, "amount": 300000, "commission": 5000}
    assert api.put("/admin/commission/10", headers=ADMIN).status_code == 200
    finish(api, client, usta, 100000)
    assert api.get("/me/earnings",
                   headers=usta).json()["all"]["commission"] == 15000
    assert api.get("/me/earnings", headers=usta).json()["balance"] == 5000


def test_client_confirms_amount(api):
    _, client = user(api)
    _, usta = master(api)
    finish(api, client, usta, 100000)
    oid = api.get("/orders", headers=client).json()[0]["id"]
    url = f"/orders/{oid}/confirm"
    assert api.post(url, headers=usta,
                    json={"amount": 100000}).status_code == 404
    r = api.post(url, headers=client, json={"amount": 150000})
    assert r.json() == {"match": False}
    assert api.post(url, headers=client,
                    json={"amount": 100000}).status_code == 409
    rows = api.get("/admin/disputes", headers=ADMIN).json()
    assert rows[0]["client_amount"] == 150000
