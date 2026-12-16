"""MarunSoft: order, delivery and reservation desk for the cafe & restaurant database.

Flask + pymssql. Every screen talks to KafeRestoranDB with hand-written T-SQL (see db.py).
"""
import hmac
import os
import re
import time
from datetime import date, datetime, timedelta
from decimal import Decimal, InvalidOperation
from pathlib import Path
from zoneinfo import ZoneInfo

import pymssql
from flask import (Flask, abort, flash, g, redirect, render_template, request, session,
                   url_for)
from werkzeug.middleware.proxy_fix import ProxyFix

from db import execute, query
from i18n import STATUS_EN, TEXT

TZ = ZoneInfo("Europe/Istanbul")
SQL_DIR = Path(__file__).resolve().parent.parent / "sql"

ORDER_STATUSES = ["Alındı", "Hazırlanıyor", "Tamamlandı", "İptal"]
DELIVERY_NEXT = {"Hazırlanıyor": "Yolda", "Yolda": "Teslim Edildi"}
RES_STATUSES = ["Onaylandı", "Geldi", "Gelmedi", "İptal"]

app = Flask(__name__)
app.config.update(
    SECRET_KEY=os.environ["SECRET_KEY"],
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
    SESSION_COOKIE_SECURE=os.getenv("BEHIND_PROXY", "false").lower() == "true",
    PERMANENT_SESSION_LIFETIME=timedelta(hours=8),
)
if os.getenv("BEHIND_PROXY", "false").lower() == "true":
    app.wsgi_app = ProxyFix(app.wsgi_app, x_for=1, x_proto=1, x_host=1)

_failed_logins = {}


def now_local():
    return datetime.now(TZ).replace(tzinfo=None, microsecond=0)


# ---------------------------------------------------------------- language, auth, helpers

@app.before_request
def setup():
    g.statements = []
    lang = request.args.get("lang")
    if lang in ("tr", "en"):
        session["lang"] = lang
    g.lang = session.get("lang", "tr")
    if request.endpoint not in ("login", "static") and not session.get("admin"):
        return redirect(url_for("login", next=request.path))
    if request.method == "POST" and request.endpoint not in ("login",):
        if not hmac.compare_digest(request.form.get("csrf", ""), session.get("csrf", "")):
            abort(400)


@app.context_processor
def helpers():
    def t(key):
        tr, en = TEXT[key]
        return en if g.get("lang") == "en" else tr

    def st(value):
        return STATUS_EN.get(value, value) if g.get("lang") == "en" else value

    def money(value):
        return "—" if value is None else f"{Decimal(value):,.2f} ₺".replace(",", " ")

    def when(value, fmt="%d.%m.%Y %H:%M"):
        return "—" if value is None else value.strftime(fmt)

    if "csrf" not in session:
        session["csrf"] = os.urandom(16).hex()
    def status_class(value):
        return {"Alındı": "new", "Hazırlanıyor": "busy", "Yolda": "busy", "Onaylandı": "new",
                "Tamamlandı": "done", "Teslim Edildi": "done", "Geldi": "done",
                "İptal": "off", "Gelmedi": "off"}.get(value, "")

    return dict(t=t, st=st, money=money, when=when, status_class=status_class, csrf=session["csrf"],
                business=os.getenv("BUSINESS_NAME", "Marun Kafe"))


def tr_en(tr, en):
    return en if g.get("lang") == "en" else tr


def form_int(name, low=None, high=None):
    try:
        value = int(request.form.get(name, ""))
    except ValueError:
        raise ValueError(name)
    if (low is not None and value < low) or (high is not None and value > high):
        raise ValueError(name)
    return value


def db_message(exc):
    """Turn SQL Server errors into a short message without leaking internals."""
    text = str(exc)
    for marker, (tr, en) in {
        "UX_Rezervasyon_AktifSlot": ("Bu masa o gün aynı saatte zaten ayrılmış.",
                                     "This table is already booked at that time."),
        "CK_Rezervasyon_Saat": ("Bitiş saati başlangıçtan sonra olmalı.", "End time must be after start time."),
        "CK_Siparis_TipeGore": ("Masa siparişi masa, paket sipariş müşteri ister.",
                                "Table orders need a table, delivery orders need a customer."),
        "CK_Teslimat_Zaman": ("Teslim zamanı çıkış zamanından önce olamaz.", "Delivery time cannot precede dispatch."),
    }.items():
        if marker in text:
            return tr_en(tr, en)
    number = exc.args[0] if exc.args and isinstance(exc.args[0], int) else None
    if number in THROWN:
        return tr_en(*THROWN[number])
    return tr_en("Veritabanı işlemi tamamlanamadı.", "The database operation failed.")


# Error numbers raised with THROW in the T-SQL batches below.
THROWN = {
    50001: ("Kapanmış siparişten ürün çıkarılamaz.", "Items cannot be removed from a closed order."),
    50002: ("Siparişin son ürünü çıkarılamaz; siparişi iptal edin.",
            "The last item cannot be removed; cancel the order instead."),
    50010: ("Adres bulunamadı.", "Address not found."),
    50011: ("Satışta olmayan ürün seçildi.", "A product that is not on sale was chosen."),
    50020: ("Bu teslimat ilerletilemez.", "This delivery cannot be advanced."),
    50030: ("Kişi sayısı masanın kapasitesini aşıyor.", "Party size exceeds the table capacity."),
    50031: ("Masa bu saat aralığında dolu.", "The table is taken in this time range."),
}


@app.errorhandler(pymssql.OperationalError)
def db_down(_exc):
    return render_template("error.html", title="MarunSoft",
                           message=tr_en("Veritabanına şu an ulaşılamıyor. Birkaç saniye sonra yenileyin.",
                                         "The database is not reachable right now. Refresh in a few seconds.")), 503


# ---------------------------------------------------------------- login

@app.route("/giris", methods=["GET", "POST"])
def login():
    error = None
    if request.method == "POST":
        ip = request.remote_addr or "?"
        fails = [t for t in _failed_logins.get(ip, []) if t > time.time() - 600]
        if len(fails) >= 5:
            error = tr_en("Çok fazla hatalı deneme. 10 dakika sonra tekrar deneyin.",
                          "Too many failed attempts. Try again in 10 minutes.")
        elif hmac.compare_digest(request.form.get("password", "").encode(),
                                 os.environ["ADMIN_PASSWORD"].encode()):
            _failed_logins.pop(ip, None)
            lang = session.get("lang", "tr")
            session.clear()
            session.update(admin=True, lang=lang, csrf=os.urandom(16).hex())
            session.permanent = True
            target = request.args.get("next", "/")
            return redirect(target if target.startswith("/") and not target.startswith("//") else "/")
        else:
            _failed_logins[ip] = fails + [time.time()]
            error = tr_en("Parola yanlış.", "Wrong password.")
    return render_template("login.html", title=tr_en("Giriş", "Sign in"), error=error)


@app.post("/cikis")
def logout():
    session.clear()
    return redirect(url_for("login"))


# ---------------------------------------------------------------- dashboard

@app.get("/")
def dashboard():
    try:
        day = date.fromisoformat(request.args.get("tarih", ""))
    except ValueError:
        day = now_local().date()
    revenue = query("EXEC dbo.usp_GunlukCiroRaporu @Tarih = %s", (day,))
    open_orders = query("""
        SELECT SiparisID, SiparisTipi, SiparisZamani, MasaNo, Musteri, Durum, GenelToplam
        FROM dbo.vw_SiparisOzeti
        WHERE Durum IN (N'Alındı', N'Hazırlanıyor')
        ORDER BY SiparisZamani""")
    deliveries = query("""
        SELECT t.Durum, COUNT(*) AS Adet
        FROM dbo.Teslimat t
        WHERE t.Durum IN (N'Hazırlanıyor', N'Yolda')
        GROUP BY t.Durum""")
    upcoming = query("""
        SELECT TOP 5 r.RezervasyonTarihi, r.BaslangicSaati, ms.MasaNo, r.KisiSayisi,
               m.Ad + N' ' + m.Soyad AS Musteri
        FROM dbo.Rezervasyon r
        JOIN dbo.Musteri m ON m.MusteriID = r.MusteriID
        JOIN dbo.Masa ms   ON ms.MasaID   = r.MasaID
        WHERE r.Durum = N'Onaylandı' AND r.RezervasyonTarihi >= %s
        ORDER BY r.RezervasyonTarihi, r.BaslangicSaati""", (now_local().date(),))
    total = sum((row["ToplamCiro"] or 0) for row in revenue)
    return render_template("dashboard.html", title=tr_en("Genel bakış", "Overview"), day=day,
                           revenue=revenue, total=total, open_orders=open_orders,
                           deliveries={d["Durum"]: d["Adet"] for d in deliveries}, upcoming=upcoming)


# ---------------------------------------------------------------- orders

@app.get("/siparisler")
def orders():
    kind = request.args.get("tip", "")
    status = request.args.get("durum", "")
    rows = query("""
        SELECT SiparisID, SiparisTipi, SiparisZamani, MasaNo, Musteri, Durum,
               UrunToplami, TeslimatUcreti, GenelToplam
        FROM dbo.vw_SiparisOzeti
        WHERE (%s = '' OR SiparisTipi = %s)
          AND (%s = '' OR Durum = %s)
        ORDER BY SiparisZamani DESC""", (kind, kind, status, status))
    return render_template("orders.html", title=tr_en("Siparişler", "Orders"), rows=rows,
                           kind=kind, status=status, statuses=ORDER_STATUSES)


@app.get("/siparisler/<int:order_id>")
def order_detail(order_id):
    head = query("""
        SELECT s.SiparisID, s.SiparisTipi, s.SiparisZamani, s.Durum, s.SiparisNotu,
               ms.MasaNo, m.Ad + N' ' + m.Soyad AS Musteri, m.Telefon
        FROM dbo.Siparis s
        LEFT JOIN dbo.Masa ms   ON ms.MasaID   = s.MasaID
        LEFT JOIN dbo.Musteri m ON m.MusteriID = s.MusteriID
        WHERE s.SiparisID = %s""", (order_id,))
    if not head:
        abort(404)
    items = query("""
        SELECT d.UrunID, u.UrunAdi, k.KategoriAdi, d.Adet, d.BirimFiyat, d.Adet * d.BirimFiyat AS Tutar
        FROM dbo.SiparisDetay d
        JOIN dbo.Urun u     ON u.UrunID     = d.UrunID
        JOIN dbo.Kategori k ON k.KategoriID = u.KategoriID
        WHERE d.SiparisID = %s
        ORDER BY u.UrunAdi""", (order_id,))
    delivery = query("""
        SELECT t.Durum, t.CikisZamani, t.TeslimZamani, t.TeslimatUcreti,
               ku.Ad + N' ' + ku.Soyad AS Kurye, ku.Telefon AS KuryeTelefon,
               a.AdresBasligi, a.AcikAdres, i.IlceAdi
        FROM dbo.Teslimat t
        JOIN dbo.Kurye ku ON ku.KuryeID = t.KuryeID
        JOIN dbo.Adres a  ON a.AdresID  = t.AdresID
        JOIN dbo.Ilce i   ON i.IlceID   = a.IlceID
        WHERE t.SiparisID = %s""", (order_id,))
    total = sum(i["Tutar"] for i in items) + (delivery[0]["TeslimatUcreti"] if delivery else 0)
    return render_template("order.html", title=tr_en(f"Sipariş #{order_id}", f"Order #{order_id}"),
                           o=head[0], items=items, delivery=delivery[0] if delivery else None,
                           total=total, statuses=ORDER_STATUSES)


@app.post("/siparisler/<int:order_id>/durum")
def order_status(order_id):
    status = request.form.get("durum")
    if status not in ORDER_STATUSES:
        abort(400)
    execute("UPDATE dbo.Siparis SET Durum = %s WHERE SiparisID = %s", (status, order_id))
    flash(tr_en("Sipariş durumu güncellendi.", "Order status updated."))
    return redirect(url_for("order_detail", order_id=order_id))


@app.post("/siparisler/<int:order_id>/kalem/<int:product_id>/sil")
def order_remove_item(order_id, product_id):
    # A line can only be removed while the order is still open and keeps at least one line.
    try:
        execute("""
            SET XACT_ABORT ON;
            BEGIN TRANSACTION;
            IF NOT EXISTS (SELECT 1 FROM dbo.Siparis WHERE SiparisID = %s AND Durum IN (N'Alındı', N'Hazırlanıyor'))
                THROW 50001, N'Kapanmış siparişten ürün çıkarılamaz.', 1;
            IF (SELECT COUNT(*) FROM dbo.SiparisDetay WHERE SiparisID = %s) < 2
                THROW 50002, N'Siparişin son ürünü çıkarılamaz; siparişi iptal edin.', 1;
            DELETE FROM dbo.SiparisDetay WHERE SiparisID = %s AND UrunID = %s;
            COMMIT TRANSACTION;""", (order_id, order_id, order_id, product_id))
        flash(tr_en("Ürün siparişten çıkarıldı.", "Item removed from the order."))
    except pymssql.DatabaseError as exc:
        flash(db_message(exc), "error")
    return redirect(url_for("order_detail", order_id=order_id))


def order_form_data():
    return dict(
        tables=query("SELECT MasaID, MasaNo, Kapasite, Bolum FROM dbo.Masa WHERE AktifMi = 1 ORDER BY MasaNo"),
        customers=query("SELECT MusteriID, Ad + N' ' + Soyad AS AdSoyad, Telefon FROM dbo.Musteri ORDER BY Ad, Soyad"),
        addresses=query("""
            SELECT a.AdresID, m.Ad + N' ' + m.Soyad AS Musteri, m.Telefon, a.AdresBasligi, a.AcikAdres, i.IlceAdi
            FROM dbo.Adres a
            JOIN dbo.Musteri m ON m.MusteriID = a.MusteriID
            JOIN dbo.Ilce i    ON i.IlceID    = a.IlceID
            WHERE a.AktifMi = 1
            ORDER BY m.Ad, m.Soyad, a.AdresBasligi"""),
        couriers=query("""
            SELECT ku.KuryeID, ku.Ad + N' ' + ku.Soyad AS Kurye, ku.AracTipi, i.IlceAdi
            FROM dbo.Kurye ku JOIN dbo.Ilce i ON i.IlceID = ku.IlceID
            WHERE ku.AktifMi = 1 ORDER BY i.IlceAdi, ku.Ad"""),
        products=query("""
            SELECT u.UrunID, u.UrunAdi, u.ListeFiyati, k.KategoriAdi
            FROM dbo.Urun u JOIN dbo.Kategori k ON k.KategoriID = u.KategoriID
            WHERE u.AktifMi = 1 ORDER BY k.KategoriID, u.UrunAdi"""),
    )


@app.route("/siparisler/yeni", methods=["GET", "POST"])
def new_order():
    error = None
    if request.method == "POST":
        try:
            kind = request.form.get("tip")
            if kind not in ("MASA", "PAKET"):
                raise ValueError("tip")
            items = []
            for key, value in request.form.items():
                if key.startswith("adet_") and value.strip():
                    qty = int(value)
                    if not 0 <= qty <= 50:
                        raise ValueError("adet")
                    if qty:
                        items.append((int(key[5:]), qty))
            if not items:
                raise ValueError(tr_en("En az bir ürün seçin.", "Choose at least one product."))
            note = request.form.get("not", "").strip()[:200] or None
            order_id = create_order(kind, items, note)
            flash(tr_en(f"Sipariş #{order_id} kaydedildi.", f"Order #{order_id} saved."))
            return redirect(url_for("order_detail", order_id=order_id))
        except ValueError as exc:
            error = str(exc) if " " in str(exc) else tr_en("Form alanlarını kontrol edin.", "Check the form fields.")
        except pymssql.DatabaseError as exc:
            error = db_message(exc)
    return render_template("new_order.html", title=tr_en("Yeni sipariş", "New order"), error=error,
                           form=request.form, **order_form_data())


def create_order(kind, items, note):
    """Order header, lines and (for delivery) the delivery row in one transaction.

    Prices are read from Urun.ListeFiyati inside the batch, never taken from the browser.
    """
    lines_sql = " UNION ALL ".join(["SELECT %s AS UrunID, %s AS Adet"] * len(items))
    line_params = [v for pair in items for v in pair]
    if kind == "MASA":
        table_id = form_int("masa", 1)
        customer = request.form.get("musteri") or None
        head_sql = """
            INSERT INTO dbo.Siparis (SiparisTipi, SiparisZamani, MasaID, MusteriID, Durum, SiparisNotu)
            VALUES ('MASA', %s, %s, %s, N'Alındı', %s);"""
        head_params = [now_local(), table_id, int(customer) if customer else None, note]
        tail_sql, tail_params = "", []
    else:
        address_id = form_int("adres", 1)
        courier_id = form_int("kurye", 1)
        try:
            fee = Decimal(request.form.get("ucret", "0").replace(",", "."))
        except InvalidOperation:
            raise ValueError("ucret")
        if not Decimal(0) <= fee <= Decimal(500):
            raise ValueError("ucret")
        head_sql = """
            INSERT INTO dbo.Siparis (SiparisTipi, SiparisZamani, MasaID, MusteriID, Durum, SiparisNotu)
            SELECT 'PAKET', %s, NULL, a.MusteriID, N'Alındı', %s
            FROM dbo.Adres a WHERE a.AdresID = %s AND a.AktifMi = 1;
            IF @@ROWCOUNT = 0 THROW 50010, N'Adres bulunamadı.', 1;"""
        head_params = [now_local(), note, address_id]
        tail_sql = """
            INSERT INTO dbo.Teslimat (SiparisID, AdresID, KuryeID, TeslimatUcreti, Durum)
            VALUES (@SiparisID, %s, %s, %s, N'Hazırlanıyor');"""
        tail_params = [address_id, courier_id, fee]
    sql = f"""
        SET XACT_ABORT ON;
        DECLARE @SiparisID INT;
        BEGIN TRANSACTION;
        {head_sql}
        SET @SiparisID = SCOPE_IDENTITY();
        INSERT INTO dbo.SiparisDetay (SiparisID, UrunID, Adet, BirimFiyat)
        SELECT @SiparisID, u.UrunID, x.Adet, u.ListeFiyati
        FROM ({lines_sql}) AS x
        JOIN dbo.Urun u ON u.UrunID = x.UrunID AND u.AktifMi = 1;
        IF @@ROWCOUNT <> %s THROW 50011, N'Satışta olmayan ürün seçildi.', 1;
        {tail_sql}
        COMMIT TRANSACTION;
        SELECT @SiparisID AS SiparisID;"""
    rows = execute(sql, tuple(head_params + line_params + [len(items)] + tail_params))
    return rows[0]["SiparisID"]


# ---------------------------------------------------------------- deliveries

@app.get("/teslimatlar")
def deliveries():
    rows = query("""
        SELECT t.SiparisID, t.Durum, t.CikisZamani, t.TeslimZamani, t.TeslimatUcreti,
               s.SiparisZamani, ku.Ad + N' ' + ku.Soyad AS Kurye, i.IlceAdi,
               m.Ad + N' ' + m.Soyad AS Musteri, a.AdresBasligi,
               DATEDIFF(MINUTE, t.CikisZamani, t.TeslimZamani) AS SureDk
        FROM dbo.Teslimat t
        JOIN dbo.Siparis s ON s.SiparisID = t.SiparisID
        JOIN dbo.Kurye ku  ON ku.KuryeID  = t.KuryeID
        JOIN dbo.Adres a   ON a.AdresID   = t.AdresID
        JOIN dbo.Ilce i    ON i.IlceID    = a.IlceID
        JOIN dbo.Musteri m ON m.MusteriID = a.MusteriID
        ORDER BY CASE t.Durum WHEN N'Yolda' THEN 0 WHEN N'Hazırlanıyor' THEN 1 ELSE 2 END,
                 s.SiparisZamani DESC""")
    return render_template("deliveries.html", title=tr_en("Teslimatlar", "Deliveries"), rows=rows,
                           next_status=DELIVERY_NEXT)


@app.post("/teslimatlar/<int:order_id>/ilerlet")
def delivery_advance(order_id):
    stamp = now_local()
    try:
        execute("""
            SET XACT_ABORT ON;
            BEGIN TRANSACTION;
            UPDATE dbo.Teslimat
            SET CikisZamani = %s, Durum = N'Yolda'
            WHERE SiparisID = %s AND Durum = N'Hazırlanıyor';
            IF @@ROWCOUNT = 0
            BEGIN
                UPDATE dbo.Teslimat
                SET TeslimZamani = %s, Durum = N'Teslim Edildi'
                WHERE SiparisID = %s AND Durum = N'Yolda';
                IF @@ROWCOUNT = 0 THROW 50020, N'Bu teslimat ilerletilemez.', 1;
                UPDATE dbo.Siparis SET Durum = N'Tamamlandı' WHERE SiparisID = %s;
            END
            ELSE
                UPDATE dbo.Siparis SET Durum = N'Hazırlanıyor'
                WHERE SiparisID = %s AND Durum = N'Alındı';
            COMMIT TRANSACTION;""", (stamp, order_id, stamp, order_id, order_id, order_id))
        flash(tr_en("Teslimat güncellendi.", "Delivery updated."))
    except pymssql.DatabaseError as exc:
        flash(db_message(exc), "error")
    return redirect(request.form.get("back") or url_for("deliveries"))


# ---------------------------------------------------------------- reservations

@app.route("/rezervasyonlar", methods=["GET", "POST"])
def reservations():
    error = None
    if request.method == "POST":
        try:
            customer = form_int("musteri", 1)
            table_id = form_int("masa", 1)
            people = form_int("kisi", 1, 20)
            day = date.fromisoformat(request.form.get("tarih", ""))
            start = datetime.strptime(request.form.get("baslangic", ""), "%H:%M").time()
            end = datetime.strptime(request.form.get("bitis", ""), "%H:%M").time()
            if day < now_local().date():
                raise ValueError(tr_en("Geçmiş bir tarihe rezervasyon yapılamaz.", "Cannot book a past date."))
            if end <= start:
                raise ValueError(tr_en("Bitiş saati başlangıçtan sonra olmalı.", "End time must be after start time."))
            # Capacity and partial overlaps cannot be CHECK constraints (they read other rows),
            # so the insert itself refuses them inside one transaction.
            execute("""
                SET XACT_ABORT ON;
                BEGIN TRANSACTION;
                IF NOT EXISTS (SELECT 1 FROM dbo.Masa WITH (UPDLOCK) WHERE MasaID = %s AND AktifMi = 1 AND Kapasite >= %s)
                    THROW 50030, N'Kişi sayısı masanın kapasitesini aşıyor.', 1;
                IF EXISTS (SELECT 1 FROM dbo.Rezervasyon
                           WHERE MasaID = %s AND RezervasyonTarihi = %s AND Durum <> N'İptal'
                             AND BaslangicSaati < %s AND BitisSaati > %s)
                    THROW 50031, N'Masa bu saat aralığında dolu.', 1;
                INSERT INTO dbo.Rezervasyon (MusteriID, MasaID, RezervasyonTarihi, BaslangicSaati, BitisSaati, KisiSayisi, Durum)
                VALUES (%s, %s, %s, %s, %s, %s, N'Onaylandı');
                COMMIT TRANSACTION;""",
                    (table_id, people, table_id, day, end, start, customer, table_id, day, start, end, people))
            flash(tr_en("Rezervasyon kaydedildi.", "Reservation saved."))
            return redirect(url_for("reservations"))
        except ValueError as exc:
            error = str(exc) if " " in str(exc) else tr_en("Form alanlarını kontrol edin.", "Check the form fields.")
        except pymssql.DatabaseError as exc:
            error = db_message(exc)
    show = request.args.get("goster", "gelecek")
    rows = query("""
        SELECT r.RezervasyonID, r.RezervasyonTarihi, r.BaslangicSaati, r.BitisSaati, r.KisiSayisi, r.Durum,
               ms.MasaNo, ms.Kapasite, ms.Bolum, m.Ad + N' ' + m.Soyad AS Musteri, m.Telefon
        FROM dbo.Rezervasyon r
        JOIN dbo.Masa ms   ON ms.MasaID   = r.MasaID
        JOIN dbo.Musteri m ON m.MusteriID = r.MusteriID
        WHERE (%s = 'tum' OR r.RezervasyonTarihi >= %s)
        ORDER BY r.RezervasyonTarihi, r.BaslangicSaati""", (show, now_local().date()))
    data = order_form_data()
    return render_template("reservations.html", title=tr_en("Rezervasyonlar", "Reservations"), rows=rows,
                           error=error, form=request.form, show=show, statuses=RES_STATUSES,
                           tables=data["tables"], customers=data["customers"], today=now_local().date())


@app.post("/rezervasyonlar/<int:res_id>/durum")
def reservation_status(res_id):
    status = request.form.get("durum")
    if status not in RES_STATUSES:
        abort(400)
    try:
        execute("UPDATE dbo.Rezervasyon SET Durum = %s WHERE RezervasyonID = %s", (status, res_id))
        flash(tr_en("Rezervasyon güncellendi.", "Reservation updated."))
    except pymssql.DatabaseError as exc:
        flash(db_message(exc), "error")
    return redirect(url_for("reservations", goster=request.form.get("goster", "gelecek")))


# ---------------------------------------------------------------- menu / products

@app.route("/urunler", methods=["GET", "POST"])
def products():
    if request.method == "POST":
        try:
            product_id = form_int("urun", 1)
            price = Decimal(request.form.get("fiyat", "").replace(",", "."))
            if not Decimal(0) <= price <= Decimal(10000):
                raise ValueError("fiyat")
            active = 1 if request.form.get("aktif") else 0
            execute("UPDATE dbo.Urun SET ListeFiyati = %s, AktifMi = %s WHERE UrunID = %s",
                    (price, active, product_id))
            flash(tr_en("Ürün güncellendi. Geçmiş siparişlerdeki fiyatlar değişmez.",
                        "Product updated. Prices on past orders do not change."))
        except (ValueError, InvalidOperation):
            flash(tr_en("Geçerli bir fiyat girin.", "Enter a valid price."), "error")
        return redirect(url_for("products"))
    rows = query("""
        SELECT u.UrunID, u.UrunAdi, u.ListeFiyati, u.AktifMi, k.KategoriAdi,
               COUNT(d.SiparisID) AS SiparisSayisi, ISNULL(SUM(d.Adet), 0) AS SatilanAdet
        FROM dbo.Urun u
        JOIN dbo.Kategori k          ON k.KategoriID = u.KategoriID
        LEFT JOIN dbo.SiparisDetay d ON d.UrunID     = u.UrunID
        GROUP BY u.UrunID, u.UrunAdi, u.ListeFiyati, u.AktifMi, k.KategoriAdi, k.KategoriID
        ORDER BY k.KategoriID, u.UrunAdi""")
    return render_template("products.html", title=tr_en("Menü", "Menu"), rows=rows)


# ---------------------------------------------------------------- reports

REPORT_TITLES = [
    ("Kategorilere göre satış ve ciro", "Sales and revenue by category"),
    ("Kuryelerin teslimat performansı", "Courier delivery performance"),
    ("En çok harcama yapan müşteriler", "Top spending customers"),
    ("Birden fazla rezervasyon yapan müşteriler", "Customers with more than one reservation"),
    ("Sık sipariş edilen ürünler ve fiyat aralıkları", "Frequently ordered products and price ranges"),
]


def load_reports():
    """The five queries of 04_sorgular.sql, one per GO batch (works with or without comments)."""
    text = (SQL_DIR / "04_sorgular.sql").read_text(encoding="utf-8")
    blocks = [b.strip() for b in re.split(r"^GO\s*$", text, flags=re.M)]
    blocks = [b for b in blocks if re.search(r"^\s*SELECT\b", b, flags=re.M | re.I)]
    return [{"no": i, "title": tr_en(*REPORT_TITLES[i - 1]) if i <= len(REPORT_TITLES) else f"Sorgu {i}",
             "sql": block} for i, block in enumerate(blocks, start=1)]


@app.get("/raporlar")
def reports():
    all_reports = load_reports()
    try:
        chosen = next(r for r in all_reports if r["no"] == int(request.args.get("sorgu", "1")))
    except (StopIteration, ValueError):
        chosen = all_reports[0]
    rows = query(chosen["sql"])
    return render_template("reports.html", title=tr_en("Raporlar", "Reports"), reports=all_reports,
                           chosen=chosen, rows=rows, columns=list(rows[0].keys()) if rows else [])


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=int(os.getenv("APP_PORT", "5000")))
