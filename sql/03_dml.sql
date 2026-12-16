/* =====================================================================
   BLM3001 Veritabanı Yönetim Sistemleri - Ara Rapor 2 (Ödev 3)
   Kafe & Restoran Sipariş Takip Sistemi
   SORU 2: DML SORGULARI (DML-1 ... DML-23)

   02_ddl.sql dosyasından SONRA çalıştırın.
   Sorguları numara sırasıyla çalıştırın: UPDATE ve DELETE örnekleri,
   kendilerinden önceki INSERT'lerin verisine göre yazılmıştır.
   ===================================================================== */

USE KafeRestoranDB;
GO

/* =====================================================================
   A) INSERT: tüm tablolara örnek veri (DML-1 ... DML-13)
   Tablolar yabancı anahtar sırasına göre doldurulur.
   ===================================================================== */

/* DML-1: Ilce */
INSERT INTO Ilce (IlceAdi, IlAdi) VALUES
(N'Üsküdar',  N'İstanbul'),
(N'Kadıköy',  N'İstanbul'),
(N'Ataşehir', N'İstanbul'),
(N'Beşiktaş', N'İstanbul');
SELECT * FROM Ilce;
GO

/* DML-2: Musteri */
INSERT INTO Musteri (Ad, Soyad, Telefon, Eposta, KayitTarihi) VALUES
(N'Elif',   N'Yılmaz', '05321112233', N'elif.yilmaz@mail.com',  '2026-09-03 10:15:00'),
(N'Mert',   N'Kaya',   '05332223344', NULL,                     '2026-09-12 18:40:00'),
(N'Zeynep', N'Demir',  '05443334455', N'zeynep.demir@mail.com', '2026-10-01 12:05:00'),
(N'Can',    N'Öztürk', '05354445566', N'can.ozturk@mail.com',   '2026-10-08 20:30:00'),
(N'Ayşe',   N'Arslan', '05465556677', NULL,                     '2026-10-20 09:50:00'),
(N'Burak',  N'Çelik',  '05376667788', N'burak.celik@mail.com',  '2026-11-02 14:25:00');
SELECT * FROM Musteri;
GO

/* DML-3: Adres */
INSERT INTO Adres (MusteriID, IlceID, AdresBasligi, AcikAdres, AktifMi) VALUES
(1, 1, N'Ev', N'Altunizade Mah. Kuşbakışı Cad. No:12 D:5', 1),
(1, 3, N'İş', N'Atatürk Mah. Ataşehir Bulvarı No:40 Kat:7', 1),
(2, 2, N'Ev', N'Caferağa Mah. Moda Cad. No:88 D:3', 1),
(3, 1, N'Ev', N'Acıbadem Mah. Çeçen Sok. No:7 D:2', 1),
(4, 2, N'Ev', N'Osmanağa Mah. Mühürdar Cad. No:21 D:4', 1),
(5, 3, N'Ev', N'Barbaros Mah. Halk Cad. No:15 D:10', 1),
(6, 4, N'İş', N'Levent Mah. Büyükdere Cad. No:120 Kat:3', 1);
SELECT * FROM Adres;
GO

/* DML-4: Masa */
INSERT INTO Masa (MasaNo, Kapasite, Bolum, AktifMi) VALUES
(1, 2, N'Salon', 1),
(2, 4, N'Salon', 1),
(3, 6, N'Salon', 1),
(4, 4, N'Bahçe', 1),
(5, 8, N'Bahçe', 1),
(6, 2, N'Teras', 1);
SELECT * FROM Masa;
GO

/* DML-5: Rezervasyon */
INSERT INTO Rezervasyon (MusteriID, MasaID, RezervasyonTarihi, BaslangicSaati, BitisSaati, KisiSayisi, Durum) VALUES
(4, 5, '2026-11-07', '20:00:00', '22:00:00', 6, N'Geldi'),
(5, 3, '2026-11-14', '19:30:00', '21:30:00', 5, N'Geldi'),
(2, 4, '2026-11-15', '13:00:00', '14:30:00', 3, N'İptal'),
(3, 2, '2026-11-21', '19:00:00', '21:00:00', 4, N'Onaylandı'),
(4, 5, '2026-11-21', '20:00:00', '22:30:00', 7, N'Onaylandı'),
(1, 6, '2026-11-22', '12:30:00', '14:00:00', 2, N'Onaylandı'),
(3, 2, '2026-11-28', '19:00:00', '21:00:00', 4, N'Onaylandı');
SELECT * FROM Rezervasyon;
GO

/* DML-6: Kategori */
INSERT INTO Kategori (KategoriAdi, Aciklama) VALUES
(N'Sıcak İçecekler', N'Kahve, çay ve salep çeşitleri'),
(N'Soğuk İçecekler', N'Soğuk kahveler ve ev yapımı içecekler'),
(N'Tatlılar',        N'Günlük hazırlanan tatlılar'),
(N'Ana Yemekler',    N'Makarna ve burger çeşitleri');
SELECT * FROM Kategori;
GO

/* DML-7: Urun */
INSERT INTO Urun (KategoriID, UrunAdi, ListeFiyati, AktifMi) VALUES
(1, N'Latte',                    95.00,  1),
(1, N'Türk Kahvesi',             70.00,  1),
(1, N'Demleme Çay',              30.00,  1),
(1, N'Salep',                    85.00,  1),
(2, N'Ev Yapımı Limonata',       80.00,  1),
(2, N'Cold Brew',                105.00, 1),
(3, N'San Sebastian Cheesecake', 160.00, 1),
(3, N'Sufle',                    150.00, 0),
(4, N'Tavuklu Fettuccine',       290.00, 1),
(4, N'Klasik Burger',            340.00, 1);
SELECT * FROM Urun;
GO

/* DML-8: Kurye */
INSERT INTO Kurye (IlceID, Ad, Soyad, Telefon, AracTipi, AktifMi) VALUES
(1, N'Emre',  N'Şahin',  '05051110001', N'Motosiklet', 1),
(1, N'Selin', N'Koç',    '05051110002', N'Bisiklet',   1),
(2, N'Oğuz',  N'Aydın',  '05051110003', N'Motosiklet', 1),
(3, N'Deniz', N'Yıldız', '05051110004', N'Motosiklet', 1);
SELECT * FROM Kurye;
GO

/* DML-9: KuryeVardiya */
INSERT INTO KuryeVardiya (KuryeID, VardiyaTarihi, Vardiya) VALUES
(1, '2026-11-14', N'Sabah'),
(1, '2026-11-15', N'Sabah'),
(2, '2026-11-14', N'Akşam'),
(2, '2026-11-15', N'Akşam'),
(3, '2026-11-14', N'Akşam'),
(3, '2026-11-15', N'Akşam'),
(4, '2026-11-14', N'Akşam');
SELECT * FROM KuryeVardiya;
GO

/* DML-10: Siparis */
INSERT INTO Siparis (SiparisTipi, SiparisZamani, MasaID, MusteriID, Durum) VALUES
('MASA',  '2026-11-14 12:15:00', 1,    NULL, N'Tamamlandı'),
('MASA',  '2026-11-14 19:40:00', 3,    5,    N'Tamamlandı'),
('PAKET', '2026-11-14 13:05:00', NULL, 1,    N'Tamamlandı'),
('PAKET', '2026-11-14 20:10:00', NULL, 2,    N'Tamamlandı'),
('MASA',  '2026-11-15 13:20:00', 2,    NULL, N'Tamamlandı'),
('PAKET', '2026-11-15 11:30:00', NULL, 3,    N'Tamamlandı'),
('PAKET', '2026-11-15 21:00:00', NULL, 4,    N'Hazırlanıyor'),
('MASA',  '2026-11-15 20:45:00', 6,    NULL, N'Alındı');
SELECT * FROM Siparis;
GO

/* DML-11: SiparisDetay */
INSERT INTO SiparisDetay (SiparisID, UrunID, Adet, BirimFiyat) VALUES
(1, 1,  2, 85.00),
(1, 7,  1, 160.00),
(2, 5,  4, 80.00),
(2, 8,  2, 150.00),
(2, 9,  2, 290.00),
(2, 10, 2, 340.00),
(3, 1,  1, 85.00),
(3, 10, 1, 340.00),
(4, 6,  1, 105.00),
(4, 9,  1, 290.00),
(5, 1,  1, 95.00),
(5, 2,  2, 70.00),
(5, 7,  2, 160.00),
(6, 1,  2, 95.00),
(6, 7,  1, 160.00),
(7, 5,  2, 80.00),
(7, 10, 2, 340.00),
(8, 3,  2, 30.00),
(8, 4,  2, 85.00);
SELECT * FROM SiparisDetay;
GO

/* DML-12: Teslimat */
INSERT INTO Teslimat (SiparisID, AdresID, KuryeID, CikisZamani, TeslimZamani, TeslimatUcreti, Durum) VALUES
(3, 1, 1, '2026-11-14 13:25:00', '2026-11-14 13:45:00', 25.00, N'Teslim Edildi'),
(4, 3, 3, '2026-11-14 20:30:00', '2026-11-14 20:55:00', 30.00, N'Teslim Edildi'),
(6, 4, 1, '2026-11-15 11:50:00', '2026-11-15 12:05:00', 25.00, N'Teslim Edildi'),
(7, 5, 3, NULL,                  NULL,                  30.00, N'Hazırlanıyor');
SELECT * FROM Teslimat;
GO

/* DML-13: Varsayılan değerlerle yeni masa siparişi ve kalemleri
   SiparisZamani (DF_Siparis_SiparisZamani) ve Durum (DF_Siparis_Durum, DDL-16)
   verilmez, varsayılandan gelir. SiparisNotu sütunu DDL-15'te eklenmişti.
   Kalemlerin birim fiyatı, sipariş anındaki liste fiyatından alınır (IK-5). */
DECLARE @YeniSiparisID INT;

INSERT INTO Siparis (SiparisTipi, MasaID, SiparisNotu)
VALUES ('MASA', 4, N'Cheesecake kahveyle birlikte servis edilsin');

SET @YeniSiparisID = SCOPE_IDENTITY();

INSERT INTO SiparisDetay (SiparisID, UrunID, Adet, BirimFiyat)
SELECT @YeniSiparisID, UrunID, 1, ListeFiyati
FROM Urun
WHERE UrunAdi IN (N'Türk Kahvesi', N'San Sebastian Cheesecake');

SELECT * FROM Siparis      WHERE SiparisID = @YeniSiparisID;
SELECT * FROM SiparisDetay WHERE SiparisID = @YeniSiparisID;
GO

/* =====================================================================
   B) SELECT: WHERE, ORDER BY, DISTINCT (DML-14 ... DML-18)
   ===================================================================== */

/* DML-14: Menüdeki aktif ürünlerden 80 TL ve üzeri olanlar, pahalıdan ucuza
   (WHERE + ORDER BY) */
SELECT UrunAdi, ListeFiyati
FROM Urun
WHERE AktifMi = 1
  AND ListeFiyati >= 80
ORDER BY ListeFiyati DESC, UrunAdi;
GO

/* DML-15: En az bir rezervasyon yapmış müşteriler, her müşteri bir kez
   (DISTINCT + ORDER BY) */
SELECT DISTINCT m.Ad, m.Soyad, m.Telefon
FROM Rezervasyon r
JOIN Musteri m ON m.MusteriID = r.MusteriID
ORDER BY m.Soyad, m.Ad;
GO

/* DML-16: 21 Kasım ve sonrasındaki onaylı rezervasyonlar, tarih ve saat sırasıyla
   (WHERE + ORDER BY) */
SELECT  r.RezervasyonTarihi, r.BaslangicSaati, ms.MasaNo, ms.Bolum,
        m.Ad + N' ' + m.Soyad AS Musteri, r.KisiSayisi
FROM Rezervasyon r
JOIN Masa    ms ON ms.MasaID   = r.MasaID
JOIN Musteri m  ON m.MusteriID = r.MusteriID
WHERE r.Durum = N'Onaylandı'
  AND r.RezervasyonTarihi >= '2026-11-21'
ORDER BY r.RezervasyonTarihi, r.BaslangicSaati;
GO

/* DML-17: Henüz teslim edilmemiş paket siparişler, kurye ve adres bilgisiyle
   (WHERE ... IS NULL) */
SELECT  t.SiparisID, m.Ad + N' ' + m.Soyad AS Musteri, a.AcikAdres, i.IlceAdi,
        k.Ad + N' ' + k.Soyad AS Kurye, k.Telefon AS KuryeTelefon, t.Durum
FROM Teslimat t
JOIN Siparis s ON s.SiparisID = t.SiparisID
JOIN Musteri m ON m.MusteriID = s.MusteriID
JOIN Adres   a ON a.AdresID   = t.AdresID
JOIN Ilce    i ON i.IlceID    = a.IlceID
JOIN Kurye   k ON k.KuryeID   = t.KuryeID
WHERE t.TeslimZamani IS NULL
ORDER BY t.SiparisID;
GO

/* DML-18: 14-15 Kasım siparişlerinin tutarları, en yüksekten en düşüğe
   (WHERE + ORDER BY, toplam sorgu ile hesaplanır; tabloda saklanmaz) */
SELECT  s.SiparisID, s.SiparisTipi, s.SiparisZamani,
        SUM(d.Adet * d.BirimFiyat)                               AS UrunToplami,
        ISNULL(t.TeslimatUcreti, 0)                              AS TeslimatUcreti,
        SUM(d.Adet * d.BirimFiyat) + ISNULL(t.TeslimatUcreti, 0) AS GenelToplam
FROM Siparis s
JOIN SiparisDetay  d ON d.SiparisID = s.SiparisID
LEFT JOIN Teslimat t ON t.SiparisID = s.SiparisID
WHERE s.Durum <> N'İptal'
  AND s.SiparisZamani >= '2026-11-14' AND s.SiparisZamani < '2026-11-16'
GROUP BY s.SiparisID, s.SiparisTipi, s.SiparisZamani, t.TeslimatUcreti
ORDER BY GenelToplam DESC;
GO

/* =====================================================================
   C) UPDATE (DML-19 ... DML-21) ve D) DELETE (DML-22 ... DML-23)
   ===================================================================== */

/* DML-19: Cold Brew'in liste fiyatı 105 TL'den 115 TL'ye çıkarılır.
   Geçmiş siparişteki birim fiyat değişmez (IK-5). */
UPDATE Urun
SET ListeFiyati = 115.00
WHERE UrunAdi = N'Cold Brew';

SELECT u.UrunAdi, u.ListeFiyati AS GuncelListeFiyati,
       d.SiparisID, d.BirimFiyat AS SiparistekiFiyat
FROM Urun u
LEFT JOIN SiparisDetay d ON d.UrunID = u.UrunID
WHERE u.UrunAdi = N'Cold Brew';
GO

/* DML-20: 7 numaralı paket sipariş kuryeyle yola çıkar. */
UPDATE Teslimat
SET CikisZamani = '2026-11-15 21:20:00',
    Durum       = N'Yolda'
WHERE SiparisID = 7
  AND Durum = N'Hazırlanıyor';

SELECT SiparisID, KuryeID, CikisZamani, TeslimZamani, Durum
FROM Teslimat
WHERE SiparisID = 7;
GO

/* DML-21: Zeynep Demir 28 Kasım rezervasyonunu iptal eder. */
UPDATE Rezervasyon
SET Durum = N'İptal'
WHERE RezervasyonID = 7;

SELECT RezervasyonID, MusteriID, MasaID, RezervasyonTarihi, BaslangicSaati, Durum
FROM Rezervasyon
WHERE Durum = N'İptal'
ORDER BY RezervasyonID;
GO

/* DML-22: Müşteri 8 numaralı siparişteki Demleme Çay kalemini iptal eder.
   Siparişin diğer kalemi (Salep) yerinde kalır. */
DELETE FROM SiparisDetay
WHERE SiparisID = 8
  AND UrunID = (SELECT UrunID FROM Urun WHERE UrunAdi = N'Demleme Çay');

SELECT d.SiparisID, u.UrunAdi, d.Adet, d.BirimFiyat
FROM SiparisDetay d
JOIN Urun u ON u.UrunID = d.UrunID
WHERE d.SiparisID = 8;
GO

/* DML-23: 20 Kasım'dan önceki iptal edilmiş rezervasyonlar arşivden temizlenir.
   28 Kasım tarihli iptal (DML-21) koşula uymadığı için silinmez. */
DELETE FROM Rezervasyon
WHERE Durum = N'İptal'
  AND RezervasyonTarihi < '2026-11-20';

SELECT RezervasyonID, MusteriID, MasaID, RezervasyonTarihi, Durum
FROM Rezervasyon
ORDER BY RezervasyonID;
GO
