SET XACT_ABORT ON;
BEGIN TRAN;
CREATE TABLE dbo.TON_KHO(
    MaCN int NOT NULL REFERENCES dbo.CHI_NHANH,
    MaHM int NOT NULL REFERENCES dbo.HANG_MUC_CUNG_CAP,
    SoLuongTon int NOT NULL CHECK(SoLuongTon>=0),
    PRIMARY KEY(MaCN,MaHM)
);
CREATE TABLE dbo.HOA_DON(
    MaHD bigint IDENTITY PRIMARY KEY NONCLUSTERED,
    MaHV int NOT NULL REFERENCES dbo.HOI_VIEN,
    MaNV int NOT NULL REFERENCES dbo.NHAN_VIEN,
    MaCN int NOT NULL REFERENCES dbo.CHI_NHANH,
    NgayLap datetime2(3) NOT NULL,
    GiamGia bigint NOT NULL CHECK(GiamGia>=0),
    TongTien bigint NOT NULL CHECK(TongTien>=0),
    HinhThucThanhToan nvarchar(20) NOT NULL CHECK(HinhThucThanhToan IN(N'Tiền mặt',N'VNPay',N'Thẻ')),
    MaYeuCau uniqueidentifier NOT NULL DEFAULT NEWID() UNIQUE,
    DauVanTay binary(32) NOT NULL
);
CREATE TABLE dbo.CHI_TIET_HOA_DON(
    MaCTHD bigint IDENTITY PRIMARY KEY,
    MaHD bigint NOT NULL REFERENCES dbo.HOA_DON,
    MaHM int NOT NULL REFERENCES dbo.HANG_MUC_CUNG_CAP,
    SoLuong int NOT NULL CHECK(SoLuong>0),
    DonGia bigint NOT NULL CHECK(DonGia>0),
    UNIQUE(MaHD,MaHM)
);
-- R23–R27: chỉ ghi qua thủ tục cùng chủ sở hữu.
CREATE ROLE fitlife_d;
DENY INSERT,UPDATE,DELETE ON dbo.HOA_DON TO fitlife_d;
DENY INSERT,UPDATE,DELETE ON dbo.CHI_TIET_HOA_DON TO fitlife_d;
DENY INSERT,UPDATE,DELETE ON dbo.TON_KHO TO fitlife_d;
COMMIT;
GO
CREATE TRIGGER dbo.d_KiemTraTon ON dbo.TON_KHO AFTER INSERT,UPDATE,DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.HANG_MUC_CUNG_CAP h ON h.MaHM=i.MaHM
              WHERE h.LoaiHangMuc<>N'Sản phẩm')
        THROW 51001,N'Chỉ sản phẩm mới có tồn kho',1;
    IF EXISTS(SELECT 1 FROM deleted d WHERE d.SoLuongTon<>0 AND NOT EXISTS
              (SELECT 1 FROM inserted i WHERE i.MaCN=d.MaCN AND i.MaHM=d.MaHM))
        THROW 51002,N'Chỉ ngừng bán khi hết hàng',1;
END;
GO
