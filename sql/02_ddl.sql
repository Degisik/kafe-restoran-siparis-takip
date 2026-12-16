/* =====================================================================
   BLM3001 Veritabanı Yönetim Sistemleri - Ara Rapor 2 (Ödev 3)
   Kafe & Restoran Sipariş Takip Sistemi
   SORU 1: DDL SORGULARI (DDL-1 ... DDL-20)

   Çalıştırma: SSMS'te her DDL bloğunu sırayla seçip F5 ile çalıştırın.
   Her bloğun altındaki "Çıktı kontrolü" sorgusu, rapordaki ekran
   görüntüsünü almak içindir.

   DDL-19 ve DDL-20, Ara Rapor 1'de oluşturulan Ham_ tablolarını kullanır.
   Bu tablolar veritabanında yoksa önce 01_ham_tablolar.sql çalıştırılmalıdır.
   ===================================================================== */

/* ---------------------------------------------------------------------
   DDL-1: Veritabanının oluşturulması
   --------------------------------------------------------------------- */
IF DB_ID(N'KafeRestoranDB') IS NULL
    CREATE DATABASE KafeRestoranDB;
GO
USE KafeRestoranDB;
GO
-- Çıktı kontrolü
SELECT name AS VeritabaniAdi, create_date AS OlusturmaTarihi, collation_name AS Harmanlama
FROM sys.databases
WHERE name = N'KafeRestoranDB';
GO

/* Temiz kurulum: ana tablolar varsa yabancı anahtar bağımlılığının tersi sırayla silinir.
   (Ham_ tabloları DDL-19 ve DDL-20 için korunur.) */
DROP TABLE IF EXISTS Teslimat;
DROP TABLE IF EXISTS SiparisDetay;
DROP TABLE IF EXISTS Siparis;
DROP TABLE IF EXISTS KuryeVardiya;
DROP TABLE IF EXISTS Kurye;
DROP TABLE IF EXISTS Urun;
DROP TABLE IF EXISTS Kategori;
DROP TABLE IF EXISTS Rezervasyon;
DROP TABLE IF EXISTS Masa;
DROP TABLE IF EXISTS Adres;
DROP TABLE IF EXISTS Musteri;
DROP TABLE IF EXISTS Ilce;
GO

/* ---------------------------------------------------------------------
   DDL-2: Ilce tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Ilce (
    IlceID  INT IDENTITY(1,1) NOT NULL,
    IlceAdi NVARCHAR(50)      NOT NULL,
    IlAdi   NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_Ilce PRIMARY KEY (IlceID),
    CONSTRAINT UQ_Ilce_IlceAdi_IlAdi UNIQUE (IlceAdi, IlAdi)
);
GO

/* ---------------------------------------------------------------------
   DDL-3: Musteri tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Musteri (
    MusteriID   INT IDENTITY(1,1) NOT NULL,
    Ad          NVARCHAR(50)      NOT NULL,
    Soyad       NVARCHAR(50)      NOT NULL,
    Telefon     VARCHAR(15)       NOT NULL,
    Eposta      NVARCHAR(100)     NULL,
    KayitTarihi DATETIME2(0)      NOT NULL CONSTRAINT DF_Musteri_KayitTarihi DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Musteri PRIMARY KEY (MusteriID),
    CONSTRAINT UQ_Musteri_Telefon UNIQUE (Telefon)
);
GO

/* ---------------------------------------------------------------------
   DDL-4: Adres tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Adres (
    AdresID      INT IDENTITY(1,1) NOT NULL,
    MusteriID    INT               NOT NULL,
    IlceID       INT               NOT NULL,
    AdresBasligi NVARCHAR(30)      NOT NULL,
    AcikAdres    NVARCHAR(250)     NOT NULL,
    AktifMi      BIT               NOT NULL CONSTRAINT DF_Adres_AktifMi DEFAULT 1,
    CONSTRAINT PK_Adres PRIMARY KEY (AdresID),
    CONSTRAINT FK_Adres_Musteri FOREIGN KEY (MusteriID) REFERENCES Musteri(MusteriID),
    CONSTRAINT FK_Adres_Ilce    FOREIGN KEY (IlceID)    REFERENCES Ilce(IlceID)
);
GO

/* ---------------------------------------------------------------------
   DDL-5: Masa tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Masa (
    MasaID   INT IDENTITY(1,1) NOT NULL,
    MasaNo   SMALLINT          NOT NULL,
    Kapasite TINYINT           NOT NULL,
    Bolum    NVARCHAR(20)      NOT NULL,
    AktifMi  BIT               NOT NULL CONSTRAINT DF_Masa_AktifMi DEFAULT 1,
    CONSTRAINT PK_Masa PRIMARY KEY (MasaID),
    CONSTRAINT UQ_Masa_MasaNo UNIQUE (MasaNo),
    CONSTRAINT CK_Masa_Kapasite CHECK (Kapasite BETWEEN 1 AND 20),
    CONSTRAINT CK_Masa_Bolum CHECK (Bolum IN (N'Salon', N'Bahçe', N'Teras'))
);
GO

/* ---------------------------------------------------------------------
   DDL-6: Rezervasyon tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Rezervasyon (
    RezervasyonID     INT IDENTITY(1,1) NOT NULL,
    MusteriID         INT               NOT NULL,
    MasaID            INT               NOT NULL,
    RezervasyonTarihi DATE              NOT NULL,
    BaslangicSaati    TIME(0)           NOT NULL,
    BitisSaati        TIME(0)           NOT NULL,
    KisiSayisi        TINYINT           NOT NULL,
    Durum             NVARCHAR(15)      NOT NULL,
    CONSTRAINT PK_Rezervasyon PRIMARY KEY (RezervasyonID),
    CONSTRAINT FK_Rezervasyon_Musteri FOREIGN KEY (MusteriID) REFERENCES Musteri(MusteriID),
    CONSTRAINT FK_Rezervasyon_Masa    FOREIGN KEY (MasaID)    REFERENCES Masa(MasaID),
    CONSTRAINT CK_Rezervasyon_KisiSayisi CHECK (KisiSayisi > 0),
    CONSTRAINT CK_Rezervasyon_Durum CHECK (Durum IN (N'Onaylandı', N'Geldi', N'Gelmedi', N'İptal')),
    CONSTRAINT CK_Rezervasyon_Saat CHECK (BitisSaati > BaslangicSaati)
);
GO

/* ---------------------------------------------------------------------
   DDL-7: Kategori tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Kategori (
    KategoriID  INT IDENTITY(1,1) NOT NULL,
    KategoriAdi NVARCHAR(50)      NOT NULL,
    Aciklama    NVARCHAR(200)     NULL,
    CONSTRAINT PK_Kategori PRIMARY KEY (KategoriID),
    CONSTRAINT UQ_Kategori_KategoriAdi UNIQUE (KategoriAdi)
);
GO

/* ---------------------------------------------------------------------
   DDL-8: Urun tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Urun (
    UrunID      INT IDENTITY(1,1) NOT NULL,
    KategoriID  INT               NOT NULL,
    UrunAdi     NVARCHAR(80)      NOT NULL,
    ListeFiyati DECIMAL(8,2)      NOT NULL,
    AktifMi     BIT               NOT NULL CONSTRAINT DF_Urun_AktifMi DEFAULT 1,
    CONSTRAINT PK_Urun PRIMARY KEY (UrunID),
    CONSTRAINT FK_Urun_Kategori FOREIGN KEY (KategoriID) REFERENCES Kategori(KategoriID),
    CONSTRAINT UQ_Urun_UrunAdi UNIQUE (UrunAdi),
    CONSTRAINT CK_Urun_ListeFiyati CHECK (ListeFiyati >= 0)
);
GO

/* ---------------------------------------------------------------------
   DDL-9: Kurye tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Kurye (
    KuryeID  INT IDENTITY(1,1) NOT NULL,
    IlceID   INT               NOT NULL,
    Ad       NVARCHAR(50)      NOT NULL,
    Soyad    NVARCHAR(50)      NOT NULL,
    Telefon  VARCHAR(15)       NOT NULL,
    AracTipi NVARCHAR(20)      NOT NULL,
    AktifMi  BIT               NOT NULL CONSTRAINT DF_Kurye_AktifMi DEFAULT 1,
    CONSTRAINT PK_Kurye PRIMARY KEY (KuryeID),
    CONSTRAINT FK_Kurye_Ilce FOREIGN KEY (IlceID) REFERENCES Ilce(IlceID),
    CONSTRAINT UQ_Kurye_Telefon UNIQUE (Telefon),
    CONSTRAINT CK_Kurye_AracTipi CHECK (AracTipi IN (N'Motosiklet', N'Bisiklet', N'Otomobil'))
);
GO

/* ---------------------------------------------------------------------
   DDL-10: KuryeVardiya tablosu (birleşik birincil anahtar)
   --------------------------------------------------------------------- */
CREATE TABLE KuryeVardiya (
    KuryeID       INT          NOT NULL,
    VardiyaTarihi DATE         NOT NULL,
    Vardiya       NVARCHAR(10) NOT NULL,
    CONSTRAINT PK_KuryeVardiya PRIMARY KEY (KuryeID, VardiyaTarihi, Vardiya),
    CONSTRAINT FK_KuryeVardiya_Kurye FOREIGN KEY (KuryeID) REFERENCES Kurye(KuryeID),
    CONSTRAINT CK_KuryeVardiya_Vardiya CHECK (Vardiya IN (N'Sabah', N'Akşam'))
);
GO

/* ---------------------------------------------------------------------
   DDL-11: Siparis tablosu
   --------------------------------------------------------------------- */
CREATE TABLE Siparis (
    SiparisID     INT IDENTITY(1,1) NOT NULL,
    SiparisTipi   VARCHAR(5)        NOT NULL,
    SiparisZamani DATETIME2(0)      NOT NULL CONSTRAINT DF_Siparis_SiparisZamani DEFAULT SYSDATETIME(),
    MasaID        INT               NULL,
    MusteriID     INT               NULL,
    Durum         NVARCHAR(15)      NOT NULL,
    CONSTRAINT PK_Siparis PRIMARY KEY (SiparisID),
    CONSTRAINT FK_Siparis_Masa    FOREIGN KEY (MasaID)    REFERENCES Masa(MasaID),
    CONSTRAINT FK_Siparis_Musteri FOREIGN KEY (MusteriID) REFERENCES Musteri(MusteriID),
    CONSTRAINT CK_Siparis_SiparisTipi CHECK (SiparisTipi IN ('MASA', 'PAKET')),
    CONSTRAINT CK_Siparis_Durum CHECK (Durum IN (N'Alındı', N'Hazırlanıyor', N'Tamamlandı', N'İptal')),
    /* IK-3: masa siparişinin masası olur; paket siparişinin müşterisi olur, masası olmaz */
    CONSTRAINT CK_Siparis_TipeGore CHECK (
        (SiparisTipi = 'MASA'  AND MasaID IS NOT NULL) OR
        (SiparisTipi = 'PAKET' AND MasaID IS NULL AND MusteriID IS NOT NULL)
    )
);
GO

/* ---------------------------------------------------------------------
   DDL-12: SiparisDetay tablosu (birleşik birincil anahtar)
   --------------------------------------------------------------------- */
CREATE TABLE SiparisDetay (
    SiparisID  INT          NOT NULL,
    UrunID     INT          NOT NULL,
    Adet       SMALLINT     NOT NULL,
    BirimFiyat DECIMAL(8,2) NOT NULL,
    CONSTRAINT PK_SiparisDetay PRIMARY KEY (SiparisID, UrunID),
    CONSTRAINT FK_SiparisDetay_Siparis FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID),
    CONSTRAINT FK_SiparisDetay_Urun    FOREIGN KEY (UrunID)    REFERENCES Urun(UrunID),
    CONSTRAINT CK_SiparisDetay_Adet CHECK (Adet > 0),
    CONSTRAINT CK_SiparisDetay_BirimFiyat CHECK (BirimFiyat >= 0)
);
GO

/* ---------------------------------------------------------------------
   DDL-13: Teslimat tablosu (birincil anahtar aynı zamanda yabancı anahtar)
   --------------------------------------------------------------------- */
CREATE TABLE Teslimat (
    SiparisID      INT          NOT NULL,
    AdresID        INT          NOT NULL,
    KuryeID        INT          NOT NULL,
    CikisZamani    DATETIME2(0) NULL,
    TeslimZamani   DATETIME2(0) NULL,
    TeslimatUcreti DECIMAL(6,2) NOT NULL,
    Durum          NVARCHAR(15) NOT NULL,
    CONSTRAINT PK_Teslimat PRIMARY KEY (SiparisID),
    CONSTRAINT FK_Teslimat_Siparis FOREIGN KEY (SiparisID) REFERENCES Siparis(SiparisID),
    CONSTRAINT FK_Teslimat_Adres   FOREIGN KEY (AdresID)   REFERENCES Adres(AdresID),
    CONSTRAINT FK_Teslimat_Kurye   FOREIGN KEY (KuryeID)   REFERENCES Kurye(KuryeID),
    CONSTRAINT CK_Teslimat_TeslimatUcreti CHECK (TeslimatUcreti >= 0),
    CONSTRAINT CK_Teslimat_Durum CHECK (Durum IN (N'Hazırlanıyor', N'Yolda', N'Teslim Edildi', N'İptal')),
    CONSTRAINT CK_Teslimat_Zaman CHECK (
        TeslimZamani IS NULL OR (CikisZamani IS NOT NULL AND TeslimZamani >= CikisZamani)
    )
);
GO

/* Çıktı kontrolü (DDL-2 ... DDL-13): oluşturulan tablolar ve her tablodaki kısıtlar.
   Tek bir tablonun kısıtlarını görmek için WHERE satırındaki yorumu açın. */
SELECT  t.name                          AS Tablo,
        o.name                          AS KisitAdi,
        o.type_desc                     AS KisitTuru
FROM sys.objects o
JOIN sys.tables  t ON t.object_id = o.parent_object_id
WHERE o.type IN ('PK', 'F', 'UQ', 'C', 'D')
  AND t.name NOT LIKE N'Ham[_]%'
  -- AND t.name = N'Siparis'
ORDER BY t.create_date, o.type_desc, o.name;
GO

/* ---------------------------------------------------------------------
   DDL-14: İptal edilmemiş rezervasyonlar için filtrelenmiş tekil indeks
   (Aynı masa, aynı gün ve saatte yalnızca bir aktif rezervasyon alabilir.
    İptal edilen rezervasyonun saati yeniden ayrılabilir.)
   --------------------------------------------------------------------- */
CREATE UNIQUE NONCLUSTERED INDEX UX_Rezervasyon_AktifSlot
ON Rezervasyon (MasaID, RezervasyonTarihi, BaslangicSaati)
WHERE Durum <> N'İptal';
GO
-- Çıktı kontrolü
SELECT name AS IndeksAdi, type_desc AS Tur, is_unique AS Tekil, has_filter AS Filtreli, filter_definition AS Filtre
FROM sys.indexes
WHERE object_id = OBJECT_ID(N'Rezervasyon') AND name = N'UX_Rezervasyon_AktifSlot';
GO

/* ---------------------------------------------------------------------
   DDL-15: ALTER TABLE ... ADD (sütun ekleme)
   Siparişe müşteri notu ("acısız olsun", "zili çalmayın" gibi) yazılabilmesi için.
   --------------------------------------------------------------------- */
ALTER TABLE Siparis
ADD SiparisNotu NVARCHAR(200) NULL;
GO
-- Çıktı kontrolü
SELECT COLUMN_NAME AS Sutun, DATA_TYPE AS VeriTipi, CHARACTER_MAXIMUM_LENGTH AS Uzunluk, IS_NULLABLE AS BosOlabilir
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = N'Siparis'
ORDER BY ORDINAL_POSITION;
GO

/* ---------------------------------------------------------------------
   DDL-16: ALTER TABLE ... ADD CONSTRAINT ... DEFAULT (varsayılan değer kısıtı ekleme)
   Yeni açılan her sipariş, durum belirtilmezse "Alındı" olarak başlar.
   --------------------------------------------------------------------- */
ALTER TABLE Siparis
ADD CONSTRAINT DF_Siparis_Durum DEFAULT N'Alındı' FOR Durum;
GO
-- Çıktı kontrolü
SELECT name AS KisitAdi, COL_NAME(parent_object_id, parent_column_id) AS Sutun, definition AS VarsayilanDeger
FROM sys.default_constraints
WHERE parent_object_id = OBJECT_ID(N'Siparis');
GO

/* ---------------------------------------------------------------------
   DDL-17: ALTER TABLE ... ADD CONSTRAINT ... CHECK (kontrol kısıtı ekleme)
   Müşteri telefonu 05 ile başlayan 11 haneli cep telefonu biçiminde olmalıdır.
   --------------------------------------------------------------------- */
ALTER TABLE Musteri
ADD CONSTRAINT CK_Musteri_Telefon
CHECK (Telefon LIKE '05[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]');
GO
-- Çıktı kontrolü
SELECT name AS KisitAdi, definition AS Kural
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID(N'Musteri');
GO

/* ---------------------------------------------------------------------
   DDL-18: ALTER TABLE ... ALTER COLUMN (veri tipi / uzunluk değiştirme)
   Uzun kurumsal e-posta adresleri için Eposta 100'den 150 karaktere çıkarılır.
   --------------------------------------------------------------------- */
ALTER TABLE Musteri
ALTER COLUMN Eposta NVARCHAR(150) NULL;
GO
-- Çıktı kontrolü
SELECT COLUMN_NAME AS Sutun, DATA_TYPE AS VeriTipi, CHARACTER_MAXIMUM_LENGTH AS Uzunluk, IS_NULLABLE AS BosOlabilir
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = N'Musteri' AND COLUMN_NAME = N'Eposta';
GO

/* ---------------------------------------------------------------------
   DDL-19: TRUNCATE TABLE
   Normalizasyon gösterimi bittiği için Ham_SiparisKalemi tablosunun tüm
   satırları silinir; tablo yapısı yerinde kalır.
   --------------------------------------------------------------------- */
-- Önce: satır sayısı
SELECT COUNT(*) AS SatirSayisi_Once FROM Ham_SiparisKalemi;
GO
TRUNCATE TABLE Ham_SiparisKalemi;
GO
-- Sonra: satır sayısı 0, sütunlar duruyor
SELECT COUNT(*) AS SatirSayisi_Sonra FROM Ham_SiparisKalemi;
SELECT * FROM Ham_SiparisKalemi;
GO

/* ---------------------------------------------------------------------
   DDL-20: DROP TABLE
   Normalizasyon için kurulan Ham_ tabloları artık gerekmediği için
   yapılarıyla birlikte veritabanından kaldırılır.
   --------------------------------------------------------------------- */
-- Önce
SELECT name AS Tablo FROM sys.tables WHERE name LIKE N'Ham[_]%' ORDER BY name;
GO
DROP TABLE IF EXISTS Ham_SiparisFisi, Ham_SiparisKalemi, Ham_UrunKategori,
                     Ham_TeslimatKurye, Ham_RezervasyonDefteri, Ham_KuryeGorev;
GO
-- Sonra: Ham_ tablosu kalmamıştır, 12 ana tablo duruyor
SELECT name AS Tablo FROM sys.tables ORDER BY create_date;
GO
