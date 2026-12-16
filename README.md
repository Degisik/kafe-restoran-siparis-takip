# Kafe ve Restoran Sipariş Takip Sistemi

BLM3001 Veritabanı Yönetim Sistemleri dersi dönem projesi, Grup 4 (Marmara Üniversitesi, 2026-2027 Güz).

Masa siparişleri, rezervasyonlar ve paket teslimatları için SQL Server'da 12 tablolu bir veritabanı. Bu depoda final raporunun SQL betikleri, diyagramları ve raporlar bulunuyor.

## İçerik

- `sql/` T-SQL betikleri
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
