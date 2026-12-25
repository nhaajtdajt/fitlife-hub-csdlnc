-- Task #44: GĐ2 Module B - bảng vật lý (Microsoft SQL Server).
-- Chạy sau sql/01_tables_a.sql (cần CHI_NHANH), bằng SSMS hoặc sqlcmd -f 65001 -I -b.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    CREATE TABLE dbo.HOI_VIEN
    (
        MaHV          INT IDENTITY(1, 1) NOT NULL,
        HoTen         NVARCHAR(100) NOT NULL,
        SDT           CHAR(10) NOT NULL,
        Email         VARCHAR(100) NULL,
        CCCD          CHAR(12) NOT NULL,
        GioiTinh      NCHAR(4) NOT NULL,   -- 4 vì 'Khác' có 4 ký tự
        NgaySinh      DATE NOT NULL,
        NgayDangKy    DATE NOT NULL,
        MaCN          INT NOT NULL,
        TongChiTieu   BIGINT NOT NULL CONSTRAINT DF_HOI_VIEN_TongChiTieu DEFAULT 0,
        DiemTichLuy   INT NOT NULL CONSTRAINT DF_HOI_VIEN_DiemTichLuy DEFAULT 0,
        Hang          CHAR(10) NOT NULL CONSTRAINT DF_HOI_VIEN_Hang DEFAULT 'Silver',

        CONSTRAINT PK_HOI_VIEN PRIMARY KEY (MaHV),
        CONSTRAINT UQ_HOI_VIEN_SDT UNIQUE (SDT),
        CONSTRAINT UQ_HOI_VIEN_CCCD UNIQUE (CCCD),
        CONSTRAINT FK_HOI_VIEN_CHI_NHANH_MaCN
            FOREIGN KEY (MaCN) REFERENCES dbo.CHI_NHANH (MaCN)
            ON DELETE NO ACTION ON UPDATE NO ACTION,
        -- R04. CCCD ngắn hơn 12 bị đệm dấu cách nên cũng bị luật này chặn.
        CONSTRAINT CK_HOI_VIEN_CCCD CHECK (CCCD NOT LIKE '%[^0-9]%'),
        CONSTRAINT CK_HOI_VIEN_GioiTinh CHECK (GioiTinh IN (N'Nam', N'Nữ', N'Khác')),
        CONSTRAINT CK_HOI_VIEN_NgaySinh CHECK (NgaySinh < NgayDangKy),
        CONSTRAINT CK_HOI_VIEN_TongChiTieu CHECK (TongChiTieu >= 0),
        CONSTRAINT CK_HOI_VIEN_DiemTichLuy CHECK (DiemTichLuy >= 0),
        -- R10. Cũng giới hạn Hang trong 3 giá trị; phải sửa TongChiTieu và Hang trong cùng một câu UPDATE.
        CONSTRAINT CK_HOI_VIEN_HangDungMuc CHECK
        (
            (Hang = 'Silver'   AND TongChiTieu <  20000000) OR
            (Hang = 'Gold'     AND TongChiTieu >= 20000000 AND TongChiTieu < 50000000) OR
            (Hang = 'Platinum' AND TongChiTieu >= 50000000)
        )
    );

    -- Danh mục dùng chung: B quản lý dòng gói, D quản lý dòng loại Sản phẩm.
    CREATE TABLE dbo.HANG_MUC_CUNG_CAP
    (
        MaHM            INT IDENTITY(1, 1) NOT NULL,
        TenSanPham      NVARCHAR(150) NOT NULL,
        LoaiHangMuc     NVARCHAR(30) NOT NULL,
        Gia             BIGINT NOT NULL,
        ThoiHanThang    INT NULL,
        SoBuoiBanDau    INT NULL,
        DangKinhDoanh   BIT NOT NULL CONSTRAINT DF_HANG_MUC_CUNG_CAP_DangKinhDoanh DEFAULT 1,

        CONSTRAINT PK_HANG_MUC_CUNG_CAP PRIMARY KEY (MaHM),
        CONSTRAINT CK_HANG_MUC_CUNG_CAP_Gia CHECK (Gia > 0),
        -- R05. CHECK cho qua khi kết quả là UNKNOWN nên phải ghi rõ IS NOT NULL.
        CONSTRAINT CK_HANG_MUC_CUNG_CAP_TheoLoai CHECK
        (
            (LoaiHangMuc IN (N'Gym', N'Yoga')
                AND ThoiHanThang IS NOT NULL AND ThoiHanThang IN (1, 3, 6, 12)
                AND SoBuoiBanDau IS NULL)
         OR (LoaiHangMuc = N'PT'
                AND ThoiHanThang IS NOT NULL AND ThoiHanThang IN (3, 6, 12)
                AND SoBuoiBanDau IS NOT NULL AND SoBuoiBanDau > 0)
         OR (LoaiHangMuc IN (N'Spa', N'Vé lượt')
                AND ThoiHanThang IS NULL
                AND SoBuoiBanDau IS NOT NULL AND SoBuoiBanDau = 1)
         OR (LoaiHangMuc = N'Sản phẩm'
                AND ThoiHanThang IS NULL AND SoBuoiBanDau IS NULL)
        )
    );

    -- Mỗi dòng là một gói đã mua; MaGHV cũng là mã QR quét cổng.
    CREATE TABLE dbo.GOI_HOI_VIEN
    (
        MaGHV           INT IDENTITY(1, 1) NOT NULL,
        MaHV            INT NOT NULL,
        MaHM            INT NOT NULL,
        NgayKichHoat    DATE NOT NULL,
        NgayHetHan      DATE NOT NULL,
        SoBuoiConLai    INT NULL,          -- Gym/Yoga để trống

        CONSTRAINT PK_GOI_HOI_VIEN PRIMARY KEY (MaGHV),
        CONSTRAINT FK_GOI_HOI_VIEN_HOI_VIEN_MaHV
            FOREIGN KEY (MaHV) REFERENCES dbo.HOI_VIEN (MaHV)
            ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT FK_GOI_HOI_VIEN_HANG_MUC_CUNG_CAP_MaHM
            FOREIGN KEY (MaHM) REFERENCES dbo.HANG_MUC_CUNG_CAP (MaHM)
            ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT CK_GOI_HOI_VIEN_Ngay CHECK (NgayHetHan > NgayKichHoat),
        CONSTRAINT CK_GOI_HOI_VIEN_SoBuoiConLai CHECK (SoBuoiConLai >= 0)
        -- R12 cần đối chiếu HANG_MUC_CUNG_CAP (không phải Sản phẩm, ngày hết hạn đúng
        -- thời hạn, số buổi còn lại <= ban đầu) nên CHECK không làm được: thủ tục tạo gói đảm nhận.
    );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
