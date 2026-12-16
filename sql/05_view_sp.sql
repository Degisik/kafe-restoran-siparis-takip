/* Final raporu 10.5 ve 10.6: vw_SiparisOzeti görünümü ve usp_GunlukCiroRaporu yordamı. */

USE KafeRestoranDB;
GO

CREATE OR ALTER VIEW dbo.vw_SiparisOzeti
AS
SELECT  s.SiparisID,
        s.SiparisTipi,
        s.SiparisZamani,
        ms.MasaNo,
        m.Ad + N' ' + m.Soyad        AS Musteri,
        s.Durum,
        SUM(d.Adet * d.BirimFiyat)   AS UrunToplami,
        ISNULL(t.TeslimatUcreti, 0)  AS TeslimatUcreti,
        SUM(d.Adet * d.BirimFiyat) + ISNULL(t.TeslimatUcreti, 0) AS GenelToplam
FROM dbo.Siparis s
INNER JOIN dbo.SiparisDetay d  ON d.SiparisID  = s.SiparisID
LEFT JOIN  dbo.Masa         ms ON ms.MasaID    = s.MasaID
LEFT JOIN  dbo.Musteri      m  ON m.MusteriID  = s.MusteriID
LEFT JOIN  dbo.Teslimat     t  ON t.SiparisID  = s.SiparisID
GROUP BY s.SiparisID, s.SiparisTipi, s.SiparisZamani, ms.MasaNo,
         m.Ad, m.Soyad, s.Durum, t.TeslimatUcreti;
GO
CREATE OR ALTER PROCEDURE dbo.usp_GunlukCiroRaporu
    @Tarih DATE
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  SiparisTipi,
            COUNT(*)            AS SiparisSayisi,
            SUM(UrunToplami)    AS UrunCirosu,
            SUM(TeslimatUcreti) AS TeslimatGeliri,
            SUM(GenelToplam)    AS ToplamCiro
    FROM dbo.vw_SiparisOzeti
    WHERE CAST(SiparisZamani AS DATE) = @Tarih
      AND Durum <> N'İptal'
    GROUP BY SiparisTipi
    ORDER BY SiparisTipi;
END;
GO

SELECT SiparisID, SiparisTipi, MasaNo, Musteri, Durum,
       UrunToplami, TeslimatUcreti, GenelToplam
FROM dbo.vw_SiparisOzeti
WHERE SiparisZamani >= '2026-11-14'
  AND SiparisZamani <  '2026-11-16'
ORDER BY GenelToplam DESC;

EXEC dbo.usp_GunlukCiroRaporu @Tarih = '2026-11-14';
EXEC dbo.usp_GunlukCiroRaporu @Tarih = '2026-11-15';
GO
