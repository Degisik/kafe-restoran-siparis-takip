/* Final raporu 8. bölüm: beş sorgu. 14-15 Kasım 2026 siparişleri esas alınır. */

USE KafeRestoranDB;
GO

-- Sorgu 1: Kategorilere göre satış ve ciro
SELECT  k.KategoriAdi,
        COUNT(DISTINCT s.SiparisID)   AS SiparisSayisi,
        SUM(d.Adet)                   AS SatilanAdet,
        SUM(d.Adet * d.BirimFiyat)    AS Ciro
FROM dbo.Kategori k
INNER JOIN dbo.Urun         u ON u.KategoriID = k.KategoriID
INNER JOIN dbo.SiparisDetay d ON d.UrunID     = u.UrunID
INNER JOIN dbo.Siparis      s ON s.SiparisID  = d.SiparisID
WHERE s.Durum <> N'İptal'
  AND s.SiparisZamani >= '2026-11-14'
  AND s.SiparisZamani <  '2026-11-16'
GROUP BY k.KategoriAdi
HAVING SUM(d.Adet * d.BirimFiyat) >= 800
ORDER BY Ciro DESC;
GO

-- Sorgu 2: Kuryelerin teslimat performansı
SELECT  ku.Ad + N' ' + ku.Soyad AS Kurye,
        i.IlceAdi               AS GorevIlcesi,
        COUNT(*)                AS TeslimatSayisi,
        CAST(AVG(1.0 * DATEDIFF(MINUTE, t.CikisZamani, t.TeslimZamani))
             AS DECIMAL(5,1))   AS OrtalamaSureDk,
        MAX(DATEDIFF(MINUTE, t.CikisZamani, t.TeslimZamani)) AS EnUzunSureDk,
        SUM(t.TeslimatUcreti)   AS ToplamTeslimatUcreti
FROM dbo.Teslimat t
INNER JOIN dbo.Kurye   ku ON ku.KuryeID  = t.KuryeID
INNER JOIN dbo.Ilce    i  ON i.IlceID    = ku.IlceID
INNER JOIN dbo.Siparis s  ON s.SiparisID = t.SiparisID
WHERE t.Durum = N'Teslim Edildi'
  AND s.SiparisZamani >= '2026-11-14'
  AND s.SiparisZamani <  '2026-11-16'
GROUP BY ku.KuryeID, ku.Ad, ku.Soyad, i.IlceAdi
HAVING AVG(1.0 * DATEDIFF(MINUTE, t.CikisZamani, t.TeslimZamani)) <= 30
ORDER BY OrtalamaSureDk;
GO

-- Sorgu 3: En çok harcama yapan müşteriler
SELECT  m.Ad + N' ' + m.Soyad       AS Musteri,
        COUNT(DISTINCT s.SiparisID) AS SiparisSayisi,
        SUM(d.Adet)                 AS UrunAdedi,
        MAX(d.BirimFiyat)           AS EnPahaliUrunFiyati,
        SUM(d.Adet * d.BirimFiyat)  AS ToplamHarcama
FROM dbo.Musteri m
INNER JOIN dbo.Siparis      s ON s.MusteriID = m.MusteriID
INNER JOIN dbo.SiparisDetay d ON d.SiparisID = s.SiparisID
WHERE s.Durum <> N'İptal'
  AND s.SiparisZamani >= '2026-11-14'
  AND s.SiparisZamani <  '2026-11-16'
GROUP BY m.MusteriID, m.Ad, m.Soyad
HAVING SUM(d.Adet * d.BirimFiyat) >= 400
ORDER BY ToplamHarcama DESC;
GO

-- Sorgu 4: Birden fazla rezervasyon yapan müşteriler
SELECT  m.Ad + N' ' + m.Soyad     AS Musteri,
        COUNT(*)                  AS RezervasyonSayisi,
        SUM(CASE WHEN r.Durum = N'İptal' THEN 1 ELSE 0 END) AS IptalSayisi,
        MAX(r.KisiSayisi)         AS EnKalabalikGrup,
        MAX(ms.Kapasite)          AS EnBuyukMasaKapasitesi,
        MIN(r.RezervasyonTarihi)  AS IlkRezervasyon,
        MAX(r.RezervasyonTarihi)  AS SonRezervasyon
FROM dbo.Rezervasyon r
INNER JOIN dbo.Musteri m  ON m.MusteriID = r.MusteriID
INNER JOIN dbo.Masa    ms ON ms.MasaID   = r.MasaID
GROUP BY m.MusteriID, m.Ad, m.Soyad
HAVING COUNT(*) >= 2
ORDER BY Musteri;
GO

-- Sorgu 5: Sık sipariş edilen ürünler ve fiyat aralıkları
SELECT  u.UrunAdi,
        k.KategoriAdi,
        COUNT(DISTINCT s.SiparisID) AS SiparisSayisi,
        SUM(d.Adet)                 AS SatilanAdet,
        MIN(d.BirimFiyat)           AS EnDusukFiyat,
        MAX(d.BirimFiyat)           AS EnYuksekFiyat,
        SUM(d.Adet * d.BirimFiyat)  AS Ciro
FROM dbo.SiparisDetay d
INNER JOIN dbo.Siparis  s ON s.SiparisID  = d.SiparisID
INNER JOIN dbo.Urun     u ON u.UrunID     = d.UrunID
INNER JOIN dbo.Kategori k ON k.KategoriID = u.KategoriID
WHERE s.Durum <> N'İptal'
  AND s.SiparisZamani >= '2026-11-14'
  AND s.SiparisZamani <  '2026-11-16'
GROUP BY u.UrunID, u.UrunAdi, k.KategoriAdi
HAVING COUNT(DISTINCT s.SiparisID) >= 3
ORDER BY SiparisSayisi DESC, Ciro DESC;
GO

