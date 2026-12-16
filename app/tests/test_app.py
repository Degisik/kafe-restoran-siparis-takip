"""End-to-end tests against a throwaway local SQL Server database.

Run tests/reset_db.sh first; the tests write real rows into that database.
"""
import os
import re
from datetime import date, timedelta

os.environ.setdefault("SECRET_KEY", "test-secret")
os.environ.setdefault("ADMIN_PASSWORD", "test-password")

import pytest  # noqa: E402

import app as webapp  # noqa: E402
from db import query  # noqa: E402


@pytest.fixture()
def client():
    webapp.app.config["TESTING"] = True
    webapp._failed_logins.clear()
    with webapp.app.test_client() as c:
        yield c


def login(c):
    r = c.post("/giris", data={"password": "test-password"})
    assert r.status_code == 302
    c.get("/")
    with c.session_transaction() as s:
        return s["csrf"]


def test_login_required_and_wrong_password(client):
    assert client.get("/siparisler").status_code == 302
    r = client.post("/giris", data={"password": "nope"})
    assert "Parola yanlış" in r.get_data(as_text=True)


def test_every_page_shows_rows(client):
    login(client)
    pages = {
        "/?tarih=2026-11-14": "2210.00",
        "/siparisler": "#8",
        "/siparisler/2": "Klasik Burger",
        "/siparisler/yeni": "San Sebastian Cheesecake",
        "/teslimatlar": "Emre Şahin",
        "/rezervasyonlar?goster=tum": "Can Öztürk",
        "/urunler": "Cold Brew",
        "/raporlar?sorgu=1": "Ana Yemekler",
    }
    for url, marker in pages.items():
        r = client.get(url)
        body = r.get_data(as_text=True)
        assert r.status_code == 200, url
        assert marker in body.replace(" ", "").replace("\u202f", "") or marker in body, url


def test_reports_match_final_report(client):
    login(client)
    expected = {1: "2570.00", 2: "17.5", 3: "1880.00", 4: "Zeynep Demir", 5: "1700.00"}
    for no, marker in expected.items():
        assert marker in client.get(f"/raporlar?sorgu={no}").get_data(as_text=True), no


def test_post_without_csrf_is_rejected(client):
    login(client)
    assert client.post("/siparisler/8/durum", data={"durum": "İptal"}).status_code == 400


def test_table_order_uses_menu_price(client):
    csrf = login(client)
    r = client.post("/siparisler/yeni", data={"csrf": csrf, "tip": "MASA", "masa": "4", "adet_1": "2", "adet_7": "1"})
    assert r.status_code == 302
    oid = int(re.search(r"/siparisler/(\d+)", r.headers["Location"]).group(1))
    rows = query("SELECT UrunID, Adet, BirimFiyat FROM dbo.SiparisDetay WHERE SiparisID = %s ORDER BY UrunID", (oid,))
    prices = {r["UrunID"]: r["BirimFiyat"] for r in rows}
    listed = {r["UrunID"]: r["ListeFiyati"] for r in query("SELECT UrunID, ListeFiyati FROM dbo.Urun WHERE UrunID IN (1, 7)")}
    assert prices == listed


def test_inactive_product_rolls_back_whole_order(client):
    csrf = login(client)
    before = query("SELECT COUNT(*) AS n FROM dbo.Siparis")[0]["n"]
    r = client.post("/siparisler/yeni", data={"csrf": csrf, "tip": "MASA", "masa": "1", "adet_8": "1"})  # Sufle is inactive
    assert "Satışta olmayan" in r.get_data(as_text=True)
    assert query("SELECT COUNT(*) AS n FROM dbo.Siparis")[0]["n"] == before


def test_delivery_order_and_full_delivery_flow(client):
    csrf = login(client)
    r = client.post("/siparisler/yeni", data={"csrf": csrf, "tip": "PAKET", "adres": "6", "kurye": "4",
                                               "ucret": "30", "adet_10": "1", "adet_5": "1"})
    oid = int(re.search(r"/siparisler/(\d+)", r.headers["Location"]).group(1))
    head = query("SELECT MusteriID, MasaID FROM dbo.Siparis WHERE SiparisID = %s", (oid,))[0]
    assert head == {"MusteriID": 5, "MasaID": None}  # customer comes from the address
    client.post(f"/teslimatlar/{oid}/ilerlet", data={"csrf": csrf})
    t = query("SELECT Durum, CikisZamani FROM dbo.Teslimat WHERE SiparisID = %s", (oid,))[0]
    assert t["Durum"] == "Yolda" and t["CikisZamani"] is not None
    client.post(f"/teslimatlar/{oid}/ilerlet", data={"csrf": csrf})
    t = query("""SELECT t.Durum, t.TeslimZamani, s.Durum AS SiparisDurum FROM dbo.Teslimat t
                 JOIN dbo.Siparis s ON s.SiparisID = t.SiparisID WHERE t.SiparisID = %s""", (oid,))[0]
    assert t["Durum"] == "Teslim Edildi" and t["SiparisDurum"] == "Tamamlandı"
    r = client.post(f"/teslimatlar/{oid}/ilerlet", data={"csrf": csrf}, follow_redirects=True)
    assert "ilerletilemez" in r.get_data(as_text=True)


def test_reservation_rules(client):
    csrf = login(client)
    day = (date.today() + timedelta(days=30)).isoformat()
    base = {"csrf": csrf, "musteri": "2", "masa": "2", "tarih": day, "baslangic": "19:00", "bitis": "21:00"}
    assert client.post("/rezervasyonlar", data={**base, "kisi": "4"}).status_code == 302
    r = client.post("/rezervasyonlar", data={**base, "kisi": "2", "baslangic": "20:00", "bitis": "22:00"})
    assert "dolu" in r.get_data(as_text=True)  # partial overlap
    r = client.post("/rezervasyonlar", data={**base, "masa": "1", "kisi": "5"})
    assert "kapasitesini" in r.get_data(as_text=True)
    r = client.post("/rezervasyonlar", data={**base, "tarih": "2020-01-01", "kisi": "2"})
    assert "Geçmiş" in r.get_data(as_text=True)


def test_remove_item_keeps_last_line(client):
    csrf = login(client)
    r = client.post("/siparisler/yeni", data={"csrf": csrf, "tip": "MASA", "masa": "2", "adet_2": "1", "adet_3": "1"})
    oid = int(re.search(r"/siparisler/(\d+)", r.headers["Location"]).group(1))
    client.post(f"/siparisler/{oid}/kalem/3/sil", data={"csrf": csrf})
    r = client.post(f"/siparisler/{oid}/kalem/2/sil", data={"csrf": csrf}, follow_redirects=True)
    assert "son ürünü" in r.get_data(as_text=True)
    assert query("SELECT COUNT(*) AS n FROM dbo.SiparisDetay WHERE SiparisID = %s", (oid,))[0]["n"] == 1


def test_price_change_keeps_old_order_price(client):
    csrf = login(client)
    client.post("/urunler", data={"csrf": csrf, "urun": "6", "fiyat": "120.00", "aktif": "on"})
    assert query("SELECT ListeFiyati FROM dbo.Urun WHERE UrunID = 6")[0]["ListeFiyati"] == 120
    assert query("SELECT BirimFiyat FROM dbo.SiparisDetay WHERE SiparisID = 4 AND UrunID = 6")[0]["BirimFiyat"] == 105


def test_english_ui(client):
    login(client)
    body = client.get("/teslimatlar?lang=en").get_data(as_text=True)
    assert "Deliveries" in body and "Delivered" in body
