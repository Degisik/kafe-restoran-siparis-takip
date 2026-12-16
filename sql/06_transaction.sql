/* Final raporu 10.2 ve 10.3: paket sipariş transaction'ı ve hata durumunda geri alma. */

USE KafeRestoranDB;
GO

SET XACT_ABORT ON;

DECLARE @SiparisID INT;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO dbo.Siparis (SiparisTipi, MusteriID)
    VALUES ('PAKET', 5);

    SET @SiparisID = SCOPE_IDENTITY();

    INSERT INTO dbo.SiparisDetay (SiparisID, UrunID, Adet, BirimFiyat)
    SELECT @SiparisID, UrunID, 1, ListeFiyati
    FROM dbo.Urun
    WHERE UrunAdi IN (N'Klasik Burger', N'Ev Yapımı Limonata');

    INSERT INTO dbo.Teslimat (SiparisID, AdresID, KuryeID, TeslimatUcreti, Durum)
    VALUES (@SiparisID, 6, 4, 30.00, N'Hazırlanıyor');

    COMMIT TRANSACTION;
    SELECT N'Sipariş kaydedildi' AS Sonuc, @SiparisID AS SiparisID;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    SELECT N'İşlem geri alındı' AS Sonuc, ERROR_MESSAGE() AS Hata;
END CATCH;
GO

-- Hata durumu: olmayan kurye (FK_Teslimat_Kurye)
SELECT COUNT(*) AS OncekiSiparisSayisi FROM dbo.Siparis;
GO

SET XACT_ABORT ON;

DECLARE @SiparisID INT;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO dbo.Siparis (SiparisTipi, MusteriID)
    VALUES ('PAKET', 5);

    SET @SiparisID = SCOPE_IDENTITY();

    INSERT INTO dbo.SiparisDetay (SiparisID, UrunID, Adet, BirimFiyat)
    SELECT @SiparisID, UrunID, 1, ListeFiyati
    FROM dbo.Urun
    WHERE UrunAdi IN (N'Klasik Burger', N'Ev Yapımı Limonata');

    INSERT INTO dbo.Teslimat (SiparisID, AdresID, KuryeID, TeslimatUcreti, Durum)
    VALUES (@SiparisID, 6, 99, 30.00, N'Hazırlanıyor');

    COMMIT TRANSACTION;
    SELECT N'Sipariş kaydedildi' AS Sonuc, @SiparisID AS SiparisID;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    SELECT N'İşlem geri alındı' AS Sonuc, ERROR_MESSAGE() AS Hata;
END CATCH;
GO

SELECT COUNT(*) AS SonrakiSiparisSayisi FROM dbo.Siparis;
GO
