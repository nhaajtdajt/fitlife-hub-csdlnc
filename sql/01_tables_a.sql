-- Task #43: GĐ2 Module A - Physical Database Design (Microsoft SQL Server).
-- Chạy trong CSDL đích đã tạo, bằng SSMS hoặc sqlcmd -f 65001 -b.
-- Module A không phụ thuộc bảng của module khác; thứ tự ghép: A -> B -> C/D.
-- Script tạo mới, không phải migration/idempotent: không DROP/ghi đè bảng cũ.
-- Owner A đã chốt: PK INT IDENTITY, giữ kiểu/độ dài chuỗi và CHECK chức vụ,
-- tiền BIGINT, mọi FK NO ACTION; giữ MaCNHienTai để đồng bộ bằng job về sau.
-- Chống chồng khoảng bằng nghiệp vụ + transaction thuộc Issue #55.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    CREATE TABLE dbo.CHI_NHANH
    (
        MaCN        INT IDENTITY(1, 1) NOT NULL,
        TenCN       NVARCHAR(100) NOT NULL,
        DiaChi      NVARCHAR(255) NOT NULL,
        SDT         VARCHAR(20) NOT NULL,
        GioMoCua    TIME(0) NOT NULL,
        GioDongCua  TIME(0) NOT NULL,
        SucChua     INT NOT NULL,

        CONSTRAINT PK_CHI_NHANH PRIMARY KEY (MaCN),
        -- R01: chỉ hoạt động trong cùng ngày; không hỗ trợ qua đêm/24 giờ.
        CONSTRAINT CK_CHI_NHANH_GioHoatDong CHECK (GioMoCua < GioDongCua),
        CONSTRAINT CK_CHI_NHANH_SucChua CHECK (SucChua > 0)
    );

    CREATE TABLE dbo.NHAN_VIEN
    (
        MaNV          INT IDENTITY(1, 1) NOT NULL,
        HoTen         NVARCHAR(100) NOT NULL,
        SDT           VARCHAR(20) NOT NULL,
        ChucVu        NVARCHAR(30) NOT NULL,
        MaCNHienTai   INT NULL,
        LuongCoBan    BIGINT NOT NULL,

        CONSTRAINT PK_NHAN_VIEN PRIMARY KEY (MaNV),
        -- NULL = không có giai đoạn công tác bao phủ hôm nay (đã nghỉ việc).
        -- Không SET NULL khi xóa chi nhánh: xóa CN không phải cho NV nghỉ việc.
        CONSTRAINT FK_NHAN_VIEN_CHI_NHANH_MaCNHienTai
            FOREIGN KEY (MaCNHienTai) REFERENCES dbo.CHI_NHANH (MaCN)
            ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT CK_NHAN_VIEN_ChucVu CHECK
            (ChucVu IN (N'PT', N'Lễ tân', N'Quản lý chi nhánh', N'Nhân viên bán hàng')),
        CONSTRAINT CK_NHAN_VIEN_LuongCoBan CHECK (LuongCoBan >= 0)
        -- CHECK chỉ kiểm tra miền chức vụ, không ngăn đổi chức vụ (R02).
        -- R07: job/nghiệp vụ sau này đồng bộ MaCNHienTai từ lịch sử.
    );

    CREATE TABLE dbo.LICH_SU_CONG_TAC
    (
        MaLSCT        INT IDENTITY(1, 1) NOT NULL,
        MaNV          INT NOT NULL,
        MaCN          INT NOT NULL,
        NgayBatDau    DATE NOT NULL,
        NgayKetThuc   DATE NULL,

        CONSTRAINT PK_LICH_SU_CONG_TAC PRIMARY KEY (MaLSCT),
        CONSTRAINT UQ_LICH_SU_CONG_TAC_MaNV_NgayBatDau UNIQUE (MaNV, NgayBatDau),
        CONSTRAINT FK_LICH_SU_CONG_TAC_NHAN_VIEN_MaNV
            FOREIGN KEY (MaNV) REFERENCES dbo.NHAN_VIEN (MaNV)
            ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT FK_LICH_SU_CONG_TAC_CHI_NHANH_MaCN
            FOREIGN KEY (MaCN) REFERENCES dbo.CHI_NHANH (MaCN)
            ON DELETE NO ACTION ON UPDATE NO ACTION,
        -- Khoảng đóng hai biên; NULL là chưa xác định kết thúc, không phải hôm nay.
        CONSTRAINT CK_LICH_SU_CONG_TAC_KhoangNgay CHECK
            (NgayKetThuc IS NULL OR NgayKetThuc >= NgayBatDau)
        -- UQ không đủ chống chồng khoảng (R08): nghiệp vụ + transaction ở Issue #55.
    );

    CREATE TABLE dbo.HOA_HONG_CHI_NHANH
    (
        MaHHCN                INT IDENTITY(1, 1) NOT NULL,
        MaCN                  INT NOT NULL,
        NgayBatDau            DATE NOT NULL,
        NgayKetThuc           DATE NULL,
        MucHoaHongMoiBuoi     BIGINT NOT NULL,

        CONSTRAINT PK_HOA_HONG_CHI_NHANH PRIMARY KEY (MaHHCN),
        CONSTRAINT UQ_HOA_HONG_CHI_NHANH_MaCN_NgayBatDau UNIQUE (MaCN, NgayBatDau),
        CONSTRAINT FK_HOA_HONG_CHI_NHANH_CHI_NHANH_MaCN
            FOREIGN KEY (MaCN) REFERENCES dbo.CHI_NHANH (MaCN)
            ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT CK_HOA_HONG_CHI_NHANH_KhoangNgay CHECK
            (NgayKetThuc IS NULL OR NgayKetThuc >= NgayBatDau),
        -- Số tiền nguyên VNĐ mỗi buổi, không phải tỷ lệ phần trăm.
        CONSTRAINT CK_HOA_HONG_CHI_NHANH_MucHoaHongMoiBuoi CHECK (MucHoaHongMoiBuoi >= 0)
        -- R09 (không chồng khoảng): nghiệp vụ + transaction ở Issue #55.
        -- Cấm hồi tố/xóa lịch sử: xử lý nghiệp vụ sau.
    );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
