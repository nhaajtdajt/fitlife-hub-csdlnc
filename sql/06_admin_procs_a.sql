-- Task #80: thủ tục quản lý chi nhánh, nhân viên, mức hoa hồng của module A, dùng cho web.
-- Chạy sau 03_write_procs_a.sql và 01_tables_c.sql (đọc LICH_HEN_PT để kiểm tra lịch vướng).
-- Không lưu lịch sử lương (GĐ1): LuongCoBan là mức hiện tại. Mã lỗi: 51210-51219.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
-- Cùng khóa với a_DieuChuyenPT và C_KhoaPT: xem docs/gd2/a/protocol-a-c.md.
CREATE OR ALTER PROCEDURE dbo.a_KhoaNhanVien @MaNV INT AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @rc INT, @ten NVARCHAR(255) = CONCAT(N'FitLife:PT:', CONVERT(NVARCHAR(11), @MaNV));
    EXEC @rc = sys.sp_getapplock @Resource = @ten, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000, @DbPrincipal = 'public';
    IF @rc < 0 THROW 51201, N'Nhân viên đang được xử lý ở nơi khác, thử lại sau', 1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_DanhSachChiNhanh AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.MaCN, c.TenCN, c.DiaChi, RTRIM(c.SDT) AS SDT, c.GioMoCua, c.GioDongCua, c.SucChua, h.MucHoaHongMoiBuoi
    FROM dbo.CHI_NHANH AS c
    LEFT JOIN dbo.HOA_HONG_CHI_NHANH AS h ON h.MaCN = c.MaCN
        AND h.NgayBatDau <= CONVERT(DATE, DATEADD(HOUR, 7, SYSUTCDATETIME()))
        AND (h.NgayKetThuc IS NULL OR h.NgayKetThuc >= CONVERT(DATE, DATEADD(HOUR, 7, SYSUTCDATETIME())))
    ORDER BY c.MaCN;
END;
GO
-- @MaCN rỗng: thêm chi nhánh. Đổi giờ mở cửa không được làm lịch PT đã đặt rơi ra ngoài giờ (R15).
CREATE OR ALTER PROCEDURE dbo.a_LuuChiNhanh
    @MaCN INT, @TenCN NVARCHAR(200), @DiaChi NVARCHAR(400), @SDT VARCHAR(50), @GioMoCua TIME(0), @GioDongCua TIME(0), @SucChua INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SELECT @TenCN = NULLIF(TRIM(@TenCN), N''), @DiaChi = NULLIF(TRIM(@DiaChi), N'');
    IF @TenCN IS NULL OR LEN(@TenCN) > 100 OR @DiaChi IS NULL OR LEN(@DiaChi) > 255
       OR @SDT IS NULL OR LEN(@SDT) <> 10 OR @SDT LIKE '%[^0-9]%'
        THROW 51210, N'Tên, địa chỉ hoặc số điện thoại không hợp lệ', 1;
    BEGIN TRANSACTION;
    IF @MaCN IS NULL
    BEGIN
        INSERT dbo.CHI_NHANH (TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChua) VALUES (@TenCN, @DiaChi, @SDT, @GioMoCua, @GioDongCua, @SucChua);
        SET @MaCN = SCOPE_IDENTITY();
    END
    ELSE
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.LICH_HEN_PT WITH (HOLDLOCK) WHERE MaCN = @MaCN AND TrangThai = 0
                   AND (ThoiGianBatDau < @GioMoCua OR DATEPART(HOUR, ThoiGianBatDau) * 60 + 60 > DATEDIFF(MINUTE, '00:00', @GioDongCua)))
            THROW 51211, N'Còn lịch PT đã đặt nằm ngoài giờ mở cửa mới', 1;
        UPDATE dbo.CHI_NHANH SET TenCN = @TenCN, DiaChi = @DiaChi, SDT = @SDT, GioMoCua = @GioMoCua, GioDongCua = @GioDongCua, SucChua = @SucChua
        WHERE MaCN = @MaCN;
        IF @@ROWCOUNT = 0 THROW 51203, N'Chi nhánh không tồn tại', 1;
    END;
    COMMIT;
    SELECT @MaCN AS MaCN;
END;
GO
-- KB-A3. @MaCN rỗng: toàn hệ thống. Người đã nghỉ (MaCNHienTai rỗng) chỉ hiện khi @GomDaNghi = 1.
CREATE OR ALTER PROCEDURE dbo.a_DanhSachNhanVien
    @MaCN INT = NULL, @ChucVu NVARCHAR(30) = NULL, @GomDaNghi BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SELECT n.MaNV, n.HoTen, RTRIM(n.SDT) AS SDT, n.ChucVu, n.MaCNHienTai, c.TenCN, n.LuongCoBan
    FROM dbo.NHAN_VIEN AS n LEFT JOIN dbo.CHI_NHANH AS c ON c.MaCN = n.MaCNHienTai
    WHERE (@MaCN IS NULL OR n.MaCNHienTai = @MaCN) AND (@ChucVu IS NULL OR n.ChucVu = @ChucVu)
      AND (n.MaCNHienTai IS NOT NULL OR (@GomDaNghi = 1 AND @MaCN IS NULL))
    ORDER BY n.MaNV OPTION (RECOMPILE);
END;
GO
-- Kết quả 1: hồ sơ; 2: lịch sử công tác; 3: lịch PT đã đặt từ ngày mai (lịch vướng nếu điều chuyển hoặc nghỉ).
CREATE OR ALTER PROCEDURE dbo.a_HoSoNhanVien @MaNV INT AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME());
    SELECT n.MaNV, n.HoTen, RTRIM(n.SDT) AS SDT, n.ChucVu, n.MaCNHienTai, c.TenCN, n.LuongCoBan
    FROM dbo.NHAN_VIEN AS n LEFT JOIN dbo.CHI_NHANH AS c ON c.MaCN = n.MaCNHienTai WHERE n.MaNV = @MaNV;
    SELECT l.MaLSCT, l.MaCN, c.TenCN, l.NgayBatDau, l.NgayKetThuc
    FROM dbo.LICH_SU_CONG_TAC AS l JOIN dbo.CHI_NHANH AS c ON c.MaCN = l.MaCN WHERE l.MaNV = @MaNV ORDER BY l.NgayBatDau DESC;
    SELECT MaLH, MaCN, NgayTap, ThoiGianBatDau FROM dbo.LICH_HEN_PT
    WHERE MaNV = @MaNV AND TrangThai = 0 AND NgayTap > @HomNay ORDER BY NgayTap, ThoiGianBatDau;
END;
GO
-- Tạo nhân viên và giai đoạn công tác đầu tiên trong một giao dịch, hiệu lực ngay hôm nay.
CREATE OR ALTER PROCEDURE dbo.a_TiepNhanNhanVien
    @HoTen NVARCHAR(200), @SDT VARCHAR(50), @ChucVu NVARCHAR(30), @LuongCoBan BIGINT, @MaCN INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @HoTen = NULLIF(TRIM(@HoTen), N'');
    IF @HoTen IS NULL OR LEN(@HoTen) > 100 OR @SDT IS NULL OR LEN(@SDT) <> 10 OR @SDT LIKE '%[^0-9]%' OR @LuongCoBan IS NULL OR @LuongCoBan < 0
        THROW 51212, N'Họ tên, số điện thoại hoặc lương không hợp lệ', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaCN = @MaCN) THROW 51203, N'Chi nhánh không tồn tại', 1;
    DECLARE @MaNV INT;
    BEGIN TRANSACTION;
    INSERT dbo.NHAN_VIEN (HoTen, SDT, ChucVu, MaCNHienTai, LuongCoBan) VALUES (@HoTen, @SDT, @ChucVu, @MaCN, @LuongCoBan);
    SET @MaNV = SCOPE_IDENTITY();
    INSERT dbo.LICH_SU_CONG_TAC (MaNV, MaCN, NgayBatDau) VALUES (@MaNV, @MaCN, DATEADD(HOUR, 7, SYSUTCDATETIME()));
    COMMIT;
    SELECT @MaNV AS MaNV;
END;
GO
-- Chức vụ cố định, chi nhánh chỉ đổi qua điều chuyển (quyết định 13).
CREATE OR ALTER PROCEDURE dbo.a_CapNhatNhanVien @MaNV INT, @HoTen NVARCHAR(200), @SDT VARCHAR(50), @LuongCoBan BIGINT AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @HoTen = NULLIF(TRIM(@HoTen), N'');
    IF @HoTen IS NULL OR LEN(@HoTen) > 100 OR @SDT IS NULL OR LEN(@SDT) <> 10 OR @SDT LIKE '%[^0-9]%' OR @LuongCoBan IS NULL OR @LuongCoBan < 0
        THROW 51212, N'Họ tên, số điện thoại hoặc lương không hợp lệ', 1;
    UPDATE dbo.NHAN_VIEN SET HoTen = @HoTen, SDT = @SDT, LuongCoBan = @LuongCoBan WHERE MaNV = @MaNV AND MaCNHienTai IS NOT NULL;
    IF @@ROWCOUNT = 0 THROW 51213, N'Nhân viên không tồn tại hoặc đã nghỉ việc', 1;
END;
GO
-- Làm hết hôm nay, nghỉ từ ngày mai. Từ chối nếu còn lịch PT đã đặt từ ngày mai (quyết định 12).
CREATE OR ALTER PROCEDURE dbo.a_NghiViec @MaNV INT AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT <> 0 THROW 51200, N'Phải gọi ngoài giao dịch', 1;
    DECLARE @HomNay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME());
    BEGIN TRANSACTION;
    EXEC dbo.a_KhoaNhanVien @MaNV;
    IF EXISTS (SELECT 1 FROM dbo.LICH_HEN_PT WHERE MaNV = @MaNV AND TrangThai = 0 AND NgayTap > @HomNay)
        THROW 51208, N'Còn lịch PT đã đặt từ ngày mai', 1;
    IF EXISTS (SELECT 1 FROM dbo.LICH_SU_CONG_TAC WHERE MaNV = @MaNV AND NgayBatDau > @HomNay)
        THROW 51205, N'Đang có lần điều chuyển chờ hiệu lực', 1;
    UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc = @HomNay WHERE MaNV = @MaNV AND NgayBatDau <= @HomNay AND NgayKetThuc IS NULL;
    IF @@ROWCOUNT <> 1 THROW 51213, N'Nhân viên không tồn tại hoặc đã nghỉ việc', 1;
    COMMIT;
    SELECT @MaNV AS MaNV, DATEADD(DAY, 1, @HomNay) AS NgayHieuLuc;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_MucHoaHong @MaCN INT AS
BEGIN
    SET NOCOUNT ON;
    SELECT NgayBatDau, NgayKetThuc, MucHoaHongMoiBuoi FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN = @MaCN ORDER BY NgayBatDau DESC;
END;
GO
-- Mức mới chỉ có hiệu lực từ ngày mai, tháng đã qua không đổi (quyết định 14).
CREATE OR ALTER PROCEDURE dbo.a_DoiMucHoaHong @MaCN INT, @Muc BIGINT AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @HomNay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME()), @Khoa INT;
    BEGIN TRANSACTION;
    SELECT @Khoa = MaCN FROM dbo.CHI_NHANH WITH (UPDLOCK, HOLDLOCK) WHERE MaCN = @MaCN;
    IF @Khoa IS NULL THROW 51203, N'Chi nhánh không tồn tại', 1;
    IF @Muc IS NULL OR @Muc < 0 THROW 51214, N'Mức hoa hồng không hợp lệ', 1;
    IF EXISTS (SELECT 1 FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN = @MaCN AND NgayBatDau > @HomNay)
        THROW 51215, N'Đã có mức mới chờ hiệu lực', 1;
    UPDATE dbo.HOA_HONG_CHI_NHANH SET NgayKetThuc = @HomNay WHERE MaCN = @MaCN AND NgayKetThuc IS NULL;
    INSERT dbo.HOA_HONG_CHI_NHANH (MaCN, NgayBatDau, MucHoaHongMoiBuoi) VALUES (@MaCN, DATEADD(DAY, 1, @HomNay), @Muc);
    COMMIT;
    SELECT DATEADD(DAY, 1, @HomNay) AS NgayHieuLuc;
END;
GO
GRANT EXECUTE ON dbo.a_DanhSachChiNhanh TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_LuuChiNhanh TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_DanhSachNhanVien TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_HoSoNhanVien TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_TiepNhanNhanVien TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_CapNhatNhanVien TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_NghiViec TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_MucHoaHong TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_DoiMucHoaHong TO a_personnel_operator;
GO
