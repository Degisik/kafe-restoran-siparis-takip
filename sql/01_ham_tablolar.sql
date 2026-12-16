/* Ara Rapor 1: normalizasyon öncesi ham tablolar (Ham_). 02_ddl.sql bunları DDL-19 ve DDL-20'de kullanır. */

IF DB_ID(N'KafeRestoranDB') IS NULL
    CREATE DATABASE KafeRestoranDB;
GO
USE KafeRestoranDB;
GO

DROP TABLE IF EXISTS Ham_KuryeGorev;
DROP TABLE IF EXISTS Ham_RezervasyonDefteri;
DROP TABLE IF EXISTS Ham_TeslimatKurye;
DROP TABLE IF EXISTS Ham_UrunKategori;
DROP TABLE IF EXISTS Ham_SiparisKalemi;
DROP TABLE IF EXISTS Ham_SiparisFisi;
GO

CREATE TABLE Ham_SiparisFisi (
    SiparisNo     INT           PRIMARY KEY,
    SiparisZamani DATETIME2(0)  NOT NULL,
    MasaNo        SMALLINT      NOT NULL,
    Urunler       NVARCHAR(400) NOT NULL
);

INSERT INTO Ham_SiparisFisi VALUES
(1, '2026-11-14 12:15:00', 1, N'Latte x2, San Sebastian Cheesecake x1'),
(2, '2026-11-14 19:40:00', 3, N'Tavuklu Fettuccine x2, Klasik Burger x2, Ev Yapımı Limonata x4, Sufle x2'),
(5, '2026-11-15 13:20:00', 2, N'Türk Kahvesi x2, San Sebastian Cheesecake x2, Latte x1'),
(8, '2026-11-15 20:45:00', 6, N'Salep x2, Demleme Çay x2');

CREATE TABLE Ham_SiparisKalemi (
    SiparisID     INT          NOT NULL,
    UrunID        INT          NOT NULL,
    SiparisZamani DATETIME2(0) NOT NULL,
    MasaNo        SMALLINT     NOT NULL,
    UrunAdi       NVARCHAR(80) NOT NULL,
    ListeFiyati   DECIMAL(8,2) NOT NULL,
    Adet          SMALLINT     NOT NULL,
    BirimFiyat    DECIMAL(8,2) NOT NULL,
    PRIMARY KEY (SiparisID, UrunID)
);

INSERT INTO Ham_SiparisKalemi VALUES
(1, 1, '2026-11-14 12:15:00', 1, N'Latte',                    95.00,  2, 85.00),
(1, 7, '2026-11-14 12:15:00', 1, N'San Sebastian Cheesecake', 160.00, 1, 160.00),
(5, 1, '2026-11-15 13:20:00', 2, N'Latte',                    95.00,  1, 95.00),
(5, 2, '2026-11-15 13:20:00', 2, N'Türk Kahvesi',             70.00,  2, 70.00),
(5, 7, '2026-11-15 13:20:00', 2, N'San Sebastian Cheesecake', 160.00, 2, 160.00),
(8, 3, '2026-11-15 20:45:00', 6, N'Demleme Çay',              30.00,  2, 30.00),
(8, 4, '2026-11-15 20:45:00', 6, N'Salep',                    85.00,  2, 85.00);

CREATE TABLE Ham_UrunKategori (
    UrunID           INT           PRIMARY KEY,
    UrunAdi          NVARCHAR(80)  NOT NULL,
    ListeFiyati      DECIMAL(8,2)  NOT NULL,
    KategoriID       INT           NOT NULL,
    KategoriAdi      NVARCHAR(50)  NOT NULL,
    KategoriAciklama NVARCHAR(200) NOT NULL
);

INSERT INTO Ham_UrunKategori VALUES
(1, N'Latte',                    95.00,  1, N'Sıcak İçecekler', N'Kahve, çay ve salep çeşitleri'),
(2, N'Türk Kahvesi',             70.00,  1, N'Sıcak İçecekler', N'Kahve, çay ve salep çeşitleri'),
(4, N'Salep',                    85.00,  1, N'Sıcak İçecekler', N'Kahve, çay ve salep çeşitleri'),
(5, N'Ev Yapımı Limonata',       80.00,  2, N'Soğuk İçecekler', N'Soğuk kahveler ve ev yapımı içecekler'),
(7, N'San Sebastian Cheesecake', 160.00, 3, N'Tatlılar',        N'Günlük hazırlanan tatlılar'),
(8, N'Sufle',                    150.00, 3, N'Tatlılar',        N'Günlük hazırlanan tatlılar');

CREATE TABLE Ham_TeslimatKurye (
    SiparisID    INT           PRIMARY KEY,
    AdresID      INT           NOT NULL,
    KuryeID      INT           NOT NULL,
    KuryeAdSoyad NVARCHAR(100) NOT NULL,
    KuryeTelefon VARCHAR(15)   NOT NULL,
    AracTipi     NVARCHAR(20)  NOT NULL,
    CikisZamani  DATETIME2(0)  NULL,
    TeslimZamani DATETIME2(0)  NULL
);

INSERT INTO Ham_TeslimatKurye VALUES
(3, 1, 1, N'Emre Şahin', '05051110001', N'Motosiklet', '2026-11-14 13:25:00', '2026-11-14 13:45:00'),
(4, 3, 3, N'Oğuz Aydın', '05051110003', N'Motosiklet', '2026-11-14 20:30:00', '2026-11-14 20:55:00'),
(6, 4, 1, N'Emre Şahin', '05051110001', N'Motosiklet', '2026-11-15 11:50:00', '2026-11-15 12:05:00'),
(7, 5, 3, N'Oğuz Aydın', '05051110003', N'Motosiklet', NULL,                  NULL);

CREATE TABLE Ham_RezervasyonDefteri (
    MasaNo            SMALLINT      NOT NULL,
    RezervasyonTarihi DATE          NOT NULL,
    BaslangicSaati    TIME(0)       NOT NULL,
    MasaKapasite      TINYINT       NOT NULL,
    Bolum             NVARCHAR(20)  NOT NULL,
    MusteriTelefon    VARCHAR(15)   NOT NULL,
    MusteriAdSoyad    NVARCHAR(100) NOT NULL,
    KisiSayisi        TINYINT       NOT NULL,
    PRIMARY KEY (MasaNo, RezervasyonTarihi, BaslangicSaati)
);

INSERT INTO Ham_RezervasyonDefteri VALUES
(2, '2026-11-21', '19:00:00', 4, N'Salon', '05443334455', N'Zeynep Demir', 4),
(2, '2026-11-28', '19:00:00', 4, N'Salon', '05443334455', N'Zeynep Demir', 4),
(3, '2026-11-14', '19:30:00', 6, N'Salon', '05465556677', N'Ayşe Arslan',  5),
(4, '2026-11-15', '13:00:00', 4, N'Bahçe', '05332223344', N'Mert Kaya',    3),
(5, '2026-11-07', '20:00:00', 8, N'Bahçe', '05354445566', N'Can Öztürk',   6),
(5, '2026-11-21', '20:00:00', 8, N'Bahçe', '05354445566', N'Can Öztürk',   7),
(6, '2026-11-22', '12:30:00', 2, N'Teras', '05321112233', N'Elif Yılmaz',  2);

CREATE TABLE Ham_KuryeGorev (
    IlceAdi       NVARCHAR(50) NOT NULL,
    VardiyaTarihi DATE         NOT NULL,
    Vardiya       NVARCHAR(10) NOT NULL,
    KuryeID       INT          NOT NULL,
    PRIMARY KEY (IlceAdi, VardiyaTarihi, Vardiya)
);

INSERT INTO Ham_KuryeGorev VALUES
(N'Ataşehir', '2026-11-14', N'Akşam', 4),
(N'Kadıköy',  '2026-11-14', N'Akşam', 3),
(N'Kadıköy',  '2026-11-15', N'Akşam', 3),
(N'Üsküdar',  '2026-11-14', N'Akşam', 2),
(N'Üsküdar',  '2026-11-14', N'Sabah', 1),
(N'Üsküdar',  '2026-11-15', N'Akşam', 2),
(N'Üsküdar',  '2026-11-15', N'Sabah', 1);
GO

SELECT * FROM Ham_SiparisFisi;
SELECT * FROM Ham_SiparisKalemi;
SELECT * FROM Ham_UrunKategori;
SELECT * FROM Ham_TeslimatKurye;
SELECT * FROM Ham_RezervasyonDefteri;
SELECT * FROM Ham_KuryeGorev;
GO

-- Anomali gösterimi 1 (Örnek 2 - Silme anomalisi)
BEGIN TRAN;
    DELETE FROM Ham_SiparisKalemi WHERE SiparisID = 8;
    SELECT DISTINCT UrunID, UrunAdi, ListeFiyati FROM Ham_SiparisKalemi; -- Salep ve Demleme Çay kaybolur
ROLLBACK TRAN;
GO

-- Anomali gösterimi 2 (Örnek 3 - Güncelleme anomalisi)
BEGIN TRAN;
    UPDATE Ham_UrunKategori SET KategoriAdi = N'Kahve ve Sıcaklar' WHERE UrunID = 1;
    SELECT UrunID, UrunAdi, KategoriID, KategoriAdi FROM Ham_UrunKategori WHERE KategoriID = 1;
ROLLBACK TRAN;