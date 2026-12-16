# Kafe ve Restoran Sipariş Takip Sistemi

BLM3001 Veritabanı Yönetim Sistemleri dersi dönem projesi, Grup 4 (Marmara Üniversitesi, 2026-2027 Güz).

Masa siparişleri, rezervasyonlar ve paket teslimatları için SQL Server'da 12 tablolu bir veritabanı. Bu depoda final raporunun SQL betikleri, diyagramları ve raporlar bulunuyor.

## İçerik

- `sql/` T-SQL betikleri
- `app/` MarunSoft web arayüzü (Python, Flask, pymssql)
- `docs/` genel diyagram ve ER diyagramları (Chen ve Crow's Foot gösterimi)
- `raporlar/` Ara Rapor 1, Ara Rapor 2 ve final raporu

## Betikler

| Dosya | İçerik |
|---|---|
| 01_ham_tablolar.sql | Normalizasyon öncesi ham tablolar (Ara Rapor 1) |
| 02_ddl.sql | Veritabanı, 12 tablo, kısıtlar, indeks ve ALTER örnekleri (Ara Rapor 2) |
| 03_dml.sql | Örnek veriler, SELECT, UPDATE ve DELETE örnekleri (Ara Rapor 2) |
| 04_sorgular.sql | JOIN, GROUP BY ve HAVING içeren 5 sorgu |
| 05_view_sp.sql | vw_SiparisOzeti görünümü ve usp_GunlukCiroRaporu saklı yordamı |
| 06_transaction.sql | Paket sipariş transaction'ı ve hata durumunda geri alma |

Betikler SSMS'te numara sırasıyla çalıştırılır. 02_ddl.sql KafeRestoranDB veritabanındaki tabloları silip yeniden kurar. 06 sipariş eklediği için en son çalıştırılmalıdır.

## Arayüz (MarunSoft)

`app/` klasöründeki Flask uygulaması veritabanına pymssql ile bağlanır. ORM kullanılmadı; bütün sorgular `app/db.py` üzerinden parametreli T-SQL olarak gönderilir. Ekranlar: genel bakış (usp_GunlukCiroRaporu), siparişler (vw_SiparisOzeti), yeni masa ve paket siparişi (transaction), teslimatlar, rezervasyonlar, menü ve 04_sorgular.sql'deki raporlar. Her sayfanın altında o sayfada çalışan SQL görülebilir.

```sh
cd app
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
cp .env.example .env   # bağlantı bilgilerini ve yönetici parolasını yazın
.venv/bin/python app.py
```

Veritabanında önce 01, 02, 03 ve 05 çalıştırılmış olmalıdır. Testler için `tests/reset_db.sh` yerel bir test veritabanı kurar, ardından `python -m pytest tests` çalıştırılır.
