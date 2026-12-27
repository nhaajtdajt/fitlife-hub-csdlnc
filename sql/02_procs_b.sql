-- Task #56: GĐ2 Module B - thủ tục hội viên, gói, điểm/hạng.
-- Mọi ngày giờ tính theo giờ Việt Nam (UTC+7) như module A, C, vì SQL Server trong Docker thường chạy giờ UTC.
-- Chạy sau 01_tables_a.sql và 01_tables_b.sql. Mã lỗi của module B: 51400-51499.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
-- D gọi trong giao dịch thanh toán, sau khi ghi HOA_DON và CHI_TIET_HOA_DON, đúng một lần cho mỗi hóa đơn.
-- Trả về 0 khi thành công. Không COMMIT/ROLLBACK giao dịch của D; có lỗi thì THROW để D hoàn tác tất cả.
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatDiemHang
    @MaHD BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT = 0
        THROW 51400, N'Phải gọi trong giao dịch thanh toán', 1;

    DECLARE @MaHV INT, @TongTien BIGINT, @NgayLap DATE, @CongNam BIGINT;
    SELECT @MaHV = MaHV, @TongTien = TongTien, @NgayLap = NgayLap
    FROM dbo.HOA_DON WHERE MaHD = @MaHD;
    IF @MaHV IS NULL
        THROW 51401, N'Hóa đơn không tồn tại', 1;

    -- R12, R13: số lượng n tạo n gói, quyền lợi chụp lại từ danh mục lúc mua.
    INSERT dbo.GOI_HOI_VIEN (MaHV, MaHM, NgayKichHoat, NgayHetHan, SoBuoiConLai)
    SELECT @MaHV, m.MaHM, @NgayLap,
           CASE WHEN m.LoaiHangMuc IN (N'Spa', N'Vé lượt') THEN DATEADD(DAY, 6, @NgayLap)
                ELSE DATEADD(DAY, -1, DATEADD(MONTH, m.ThoiHanThang, @NgayLap)) END,
           m.SoBuoiBanDau
    FROM dbo.CHI_TIET_HOA_DON AS d
    JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = d.MaHM
    CROSS APPLY GENERATE_SERIES(1, d.SoLuong) AS s
    WHERE d.MaHD = @MaHD AND m.LoaiHangMuc <> N'Sản phẩm';

    -- Hóa đơn lập trước nửa đêm 31/12 nhưng xử lý sau đó không được cộng vào năm mới.
    SET @CongNam = IIF(YEAR(@NgayLap) = YEAR(DATEADD(HOUR, 7, SYSUTCDATETIME())), @TongTien, 0);

    -- R10, R11: chỉ sửa đúng một dòng hội viên, không đọc lại hóa đơn cũ.
    UPDATE dbo.HOI_VIEN
    SET TongChiTieu = TongChiTieu + @CongNam,
        DiemTichLuy = DiemTichLuy + @TongTien / 100000,
        Hang = CASE WHEN TongChiTieu + @CongNam >= 50000000 THEN 'Platinum'
                    WHEN TongChiTieu + @CongNam >= 20000000 THEN 'Gold'
                    ELSE 'Silver' END
    WHERE MaHV = @MaHV;
    RETURN 0;
END;
GO
-- QT-B5. Chạy 00:00 ngày 1/1. Tính lại từ hóa đơn năm nay nên chạy trễ hoặc chạy lại vẫn đúng.
CREATE OR ALTER PROCEDURE dbo.b_ResetHangDauNam
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT <> 0
        THROW 51402, N'Phải chạy ngoài giao dịch', 1;

    DECLARE @DauNam DATETIME2(3) = DATEFROMPARTS(YEAR(DATEADD(HOUR, 7, SYSUTCDATETIME())), 1, 1),
            @Tu INT = 0, @Den INT, @Khoa INT, @SoDongSua INT = 0;
    WHILE 1 = 1
    BEGIN
        -- Lô 2.000 dòng: dưới ngưỡng leo thang khóa cả bảng (khoảng 5.000), để thanh toán vẫn chạy.
        SELECT @Den = MAX(MaHV)
        FROM (SELECT TOP (2000) MaHV FROM dbo.HOI_VIEN WHERE MaHV > @Tu ORDER BY MaHV) AS lo;
        IF @Den IS NULL BREAK;

        BEGIN TRANSACTION;
        -- Khóa hội viên TRƯỚC khi đọc hóa đơn: thanh toán đang chạy phải xong hoặc phải đợi,
        -- nên không hóa đơn nào bị tính sót hay tính hai lần.
        SELECT @Khoa = COUNT(*) FROM dbo.HOI_VIEN WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
        WHERE MaHV > @Tu AND MaHV <= @Den;

        UPDATE v
        SET TongChiTieu = t.Tong,
            Hang = CASE WHEN t.Tong >= 50000000 THEN 'Platinum'
                        WHEN t.Tong >= 20000000 THEN 'Gold' ELSE 'Silver' END
        FROM dbo.HOI_VIEN AS v
        LEFT JOIN (SELECT MaHV, SUM(TongTien) AS Tong FROM dbo.HOA_DON
                   WHERE NgayLap >= @DauNam AND NgayLap < DATEADD(YEAR, 1, @DauNam)
                     AND MaHV > @Tu AND MaHV <= @Den
                   GROUP BY MaHV) AS h ON h.MaHV = v.MaHV
        CROSS APPLY (SELECT ISNULL(h.Tong, 0) AS Tong) AS t
        WHERE v.MaHV > @Tu AND v.MaHV <= @Den AND v.TongChiTieu <> t.Tong;
        SET @SoDongSua += @@ROWCOUNT;
        COMMIT;
        SET @Tu = @Den;
    END;
    SELECT @SoDongSua AS SoHoiVienDaSua;
END;
GO
-- QT-B1. Tham số chữ để rộng hơn cột, vì SQL Server tự cắt tham số quá dài mà không báo lỗi.
CREATE OR ALTER PROCEDURE dbo.b_DangKyHoiVien
    @HoTen NVARCHAR(200), @SDT VARCHAR(50), @Email VARCHAR(200), @CCCD VARCHAR(50),
    @GioiTinh NVARCHAR(10), @NgaySinh DATE, @MaNV INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @MaCN INT, @HomNay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME());
    SELECT @HoTen = NULLIF(TRIM(@HoTen), N''), @Email = NULLIF(TRIM(@Email), '');
    IF @HoTen IS NULL OR LEN(@HoTen) > 100 OR LEN(@Email) > 100
       OR @SDT IS NULL OR LEN(@SDT) <> 10 OR @SDT LIKE '%[^0-9]%' OR @SDT NOT LIKE '0%'
       OR @CCCD IS NULL OR LEN(@CCCD) <> 12 OR @CCCD LIKE '%[^0-9]%'
       OR @GioiTinh IS NULL OR @GioiTinh NOT IN (N'Nam', N'Nữ', N'Khác')
       OR @NgaySinh IS NULL OR @NgaySinh >= @HomNay
        THROW 51403, N'Thông tin hội viên thiếu hoặc sai định dạng', 1;
    SELECT @MaCN = MaCNHienTai FROM dbo.NHAN_VIEN WHERE MaNV = @MaNV;
    IF @MaCN IS NULL
        THROW 51404, N'Nhân viên không có chi nhánh hiện tại', 1;
    IF EXISTS (SELECT 1 FROM dbo.HOI_VIEN WHERE CCCD = @CCCD)
        THROW 51405, N'CCCD đã có hồ sơ, dùng lại hồ sơ cũ', 1;
    IF EXISTS (SELECT 1 FROM dbo.HOI_VIEN WHERE SDT = @SDT)
        THROW 51406, N'Số điện thoại đã thuộc hồ sơ khác', 1;
    -- Hai người đăng ký cùng lúc thì UNIQUE của bảng chặn người sau (lỗi 2627).
    INSERT dbo.HOI_VIEN (HoTen, SDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy, MaCN)
    VALUES (@HoTen, @SDT, @Email, @CCCD, @GioiTinh, @NgaySinh, @HomNay, @MaCN);
    SELECT CONVERT(INT, SCOPE_IDENTITY()) AS MaHV;
END;
GO
-- QT-B1: chỉ sửa thông tin liên hệ; chi tiêu, điểm, hạng không sửa tay.
CREATE OR ALTER PROCEDURE dbo.b_CapNhatHoiVien
    @MaHV INT, @HoTen NVARCHAR(200), @SDT VARCHAR(50), @Email VARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SELECT @HoTen = NULLIF(TRIM(@HoTen), N''), @Email = NULLIF(TRIM(@Email), '');
    IF @HoTen IS NULL OR LEN(@HoTen) > 100 OR LEN(@Email) > 100
       OR @SDT IS NULL OR LEN(@SDT) <> 10 OR @SDT LIKE '%[^0-9]%' OR @SDT NOT LIKE '0%'
        THROW 51403, N'Thông tin hội viên thiếu hoặc sai định dạng', 1;
    IF EXISTS (SELECT 1 FROM dbo.HOI_VIEN WHERE SDT = @SDT AND MaHV <> @MaHV)
        THROW 51406, N'Số điện thoại đã thuộc hồ sơ khác', 1;
    UPDATE dbo.HOI_VIEN SET HoTen = @HoTen, SDT = @SDT, Email = @Email WHERE MaHV = @MaHV;
    IF @@ROWCOUNT = 0
        THROW 51407, N'Hội viên không tồn tại', 1;
END;
GO
-- QT-B8, KB-B2. Truyền đúng một trong ba khóa. Kết quả 1: hội viên; kết quả 2: các gói còn hiệu lực.
CREATE OR ALTER PROCEDURE dbo.b_TraCuuHoiVien
    @MaHV INT = NULL, @SDT VARCHAR(50) = NULL, @CCCD VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME());
    IF IIF(@MaHV IS NULL, 0, 1) + IIF(@SDT IS NULL, 0, 1) + IIF(@CCCD IS NULL, 0, 1) <> 1
        THROW 51408, N'Tìm theo đúng một trong: mã, số điện thoại, CCCD', 1;
    IF @SDT IS NOT NULL  SELECT @MaHV = MaHV FROM dbo.HOI_VIEN WHERE SDT = @SDT;
    IF @CCCD IS NOT NULL SELECT @MaHV = MaHV FROM dbo.HOI_VIEN WHERE CCCD = @CCCD;

    SELECT v.MaHV, v.HoTen, v.SDT, v.Email, v.CCCD, RTRIM(v.GioiTinh) AS GioiTinh, v.NgaySinh,
           v.NgayDangKy, v.MaCN, c.TenCN, v.TongChiTieu, v.DiemTichLuy, RTRIM(v.Hang) AS Hang
    FROM dbo.HOI_VIEN AS v JOIN dbo.CHI_NHANH AS c ON c.MaCN = v.MaCN
    WHERE v.MaHV = @MaHV;

    SELECT g.MaGHV, g.MaHM, m.TenSanPham, m.LoaiHangMuc, g.NgayKichHoat, g.NgayHetHan, g.SoBuoiConLai
    FROM dbo.GOI_HOI_VIEN AS g JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = g.MaHM
    WHERE g.MaHV = @MaHV AND g.NgayHetHan >= @HomNay AND g.NgayKichHoat <= @HomNay
      AND (g.SoBuoiConLai IS NULL OR g.SoBuoiConLai > 0)
    ORDER BY g.NgayHetHan, g.MaGHV;
END;
GO
-- QT-B8: điểm từng hóa đơn suy ra từ hóa đơn, không cần bảng lịch sử điểm.
CREATE OR ALTER PROCEDURE dbo.b_LichSuDiem
    @MaHV INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MaHD, NgayLap, MaCN, TongTien, TongTien / 100000 AS Diem
    FROM dbo.HOA_DON WHERE MaHV = @MaHV ORDER BY NgayLap DESC, MaHD DESC;
END;
GO
-- QT-B2, QT-B6: danh mục gói (không gồm Sản phẩm).
CREATE OR ALTER PROCEDURE dbo.b_DanhMucGoi
    @ChiDangBan BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MaHM, TenSanPham, LoaiHangMuc, Gia, ThoiHanThang, SoBuoiBanDau, DangKinhDoanh
    FROM dbo.HANG_MUC_CUNG_CAP
    WHERE LoaiHangMuc <> N'Sản phẩm' AND (@ChiDangBan = 0 OR DangKinhDoanh = 1)
    ORDER BY LoaiHangMuc, ThoiHanThang, Gia;
END;
GO
CREATE OR ALTER PROCEDURE dbo.b_ThemGoi
    @Ten NVARCHAR(300), @Loai NVARCHAR(30), @Gia BIGINT, @ThoiHanThang INT = NULL, @SoBuoiBanDau INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Ten = NULLIF(TRIM(@Ten), N'');
    IF @Ten IS NULL OR LEN(@Ten) > 150 OR @Loai IS NULL OR @Loai = N'Sản phẩm'
        THROW 51409, N'Tên hoặc loại gói không hợp lệ', 1;
    -- Giá, thời hạn, số buổi theo loại do CHECK của bảng kiểm tra (lỗi 547).
    INSERT dbo.HANG_MUC_CUNG_CAP (TenSanPham, LoaiHangMuc, Gia, ThoiHanThang, SoBuoiBanDau)
    VALUES (@Ten, @Loai, @Gia, @ThoiHanThang, @SoBuoiBanDau);
    SELECT CONVERT(INT, SCOPE_IDENTITY()) AS MaHM;
END;
GO
-- Không cho sửa loại, thời hạn, số buổi: đổi quyền lợi thì ngừng gói cũ và thêm gói mới.
CREATE OR ALTER PROCEDURE dbo.b_SuaGoi
    @MaHM INT, @Ten NVARCHAR(300), @Gia BIGINT, @DangKinhDoanh BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Ten = NULLIF(TRIM(@Ten), N'');
    IF @Ten IS NULL OR LEN(@Ten) > 150
        THROW 51409, N'Tên hoặc loại gói không hợp lệ', 1;
    UPDATE dbo.HANG_MUC_CUNG_CAP SET TenSanPham = @Ten, Gia = @Gia, DangKinhDoanh = @DangKinhDoanh
    WHERE MaHM = @MaHM AND LoaiHangMuc <> N'Sản phẩm';
    IF @@ROWCOUNT = 0
        THROW 51410, N'Không tìm thấy gói', 1;
END;
GO
-- QT-B7: gói Gym/Yoga cuối cùng còn hiệu lực sẽ hết hạn trong @SoNgay ngày tới.
CREATE OR ALTER PROCEDURE dbo.b_SapHetHan
    @MaCN INT, @SoNgay INT = 7
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME());
    SELECT v.MaHV, v.HoTen, v.SDT, MAX(g.NgayHetHan) AS NgayHetHan
    FROM dbo.HOI_VIEN AS v
    JOIN dbo.GOI_HOI_VIEN AS g ON g.MaHV = v.MaHV
    JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = g.MaHM
    WHERE v.MaCN = @MaCN AND m.LoaiHangMuc IN (N'Gym', N'Yoga')
      AND g.NgayKichHoat <= @HomNay AND g.NgayHetHan >= @HomNay
    GROUP BY v.MaHV, v.HoTen, v.SDT
    HAVING MAX(g.NgayHetHan) <= DATEADD(DAY, @SoNgay, @HomNay)
    ORDER BY NgayHetHan, v.MaHV;
END;
GO
-- QT-B7: còn gói Gym/Yoga hiệu lực nhưng không check-in bằng gói nào trong @SoNgay ngày qua (CHECK_IN của C).
CREATE OR ALTER PROCEDURE dbo.b_LauChuaQuayLai
    @MaCN INT, @SoNgay INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME());
    SELECT v.MaHV, v.HoTen, v.SDT
    FROM dbo.HOI_VIEN AS v
    WHERE v.MaCN = @MaCN
      AND EXISTS (SELECT 1 FROM dbo.GOI_HOI_VIEN AS g
                  JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = g.MaHM
                  WHERE g.MaHV = v.MaHV AND m.LoaiHangMuc IN (N'Gym', N'Yoga')
                    AND g.NgayKichHoat <= @HomNay AND g.NgayHetHan >= @HomNay)
      AND NOT EXISTS (SELECT 1 FROM dbo.GOI_HOI_VIEN AS g
                      JOIN dbo.CHECK_IN AS c ON c.MaGHV = g.MaGHV
                      WHERE g.MaHV = v.MaHV AND c.ThoiGianVao >= DATEADD(DAY, -@SoNgay, @HomNay))
    ORDER BY v.MaHV;
END;
GO
-- QT-B7, KB-B3: hạng đã lưu sẵn nên chỉ cần đếm.
CREATE OR ALTER PROCEDURE dbo.b_ThongKeHang
AS
BEGIN
    SET NOCOUNT ON;
    -- Đếm cả ba hạng trong một lần quét; hạng không có ai vẫn hiện số 0.
    SELECT h.Hang, h.SoHoiVien,
           CONVERT(DECIMAL(5, 2), ISNULL(100.0 * h.SoHoiVien / NULLIF(d.Tong, 0), 0)) AS TyLe
    FROM (SELECT COUNT(*) AS Tong, COUNT(IIF(Hang = 'Silver', 1, NULL)) AS Silver,
                 COUNT(IIF(Hang = 'Gold', 1, NULL)) AS Gold, COUNT(IIF(Hang = 'Platinum', 1, NULL)) AS Platinum
          FROM dbo.HOI_VIEN) AS d
    CROSS APPLY (VALUES ('Silver', d.Silver, 1), ('Gold', d.Gold, 2), ('Platinum', d.Platinum, 3)) AS h (Hang, SoHoiVien, ThuTu)
    ORDER BY h.ThuTu;
END;
GO
-- R13: tài khoản ứng dụng chỉ ghi qua thủ tục, không tự thêm gói hay sửa điểm/hạng.
IF DATABASE_PRINCIPAL_ID(N'fitlife_b') IS NULL
    CREATE ROLE fitlife_b AUTHORIZATION dbo;
GO
DENY INSERT, UPDATE, DELETE ON dbo.HOI_VIEN TO fitlife_b;
DENY INSERT, UPDATE, DELETE ON dbo.HANG_MUC_CUNG_CAP TO fitlife_b;
DENY INSERT, UPDATE, DELETE ON dbo.GOI_HOI_VIEN TO fitlife_b;
GRANT EXECUTE ON dbo.b_DangKyHoiVien TO fitlife_b;
GRANT EXECUTE ON dbo.b_CapNhatHoiVien TO fitlife_b;
GRANT EXECUTE ON dbo.b_TraCuuHoiVien TO fitlife_b;
GRANT EXECUTE ON dbo.b_LichSuDiem TO fitlife_b;
GRANT EXECUTE ON dbo.b_DanhMucGoi TO fitlife_b;
GRANT EXECUTE ON dbo.b_ThemGoi TO fitlife_b;
GRANT EXECUTE ON dbo.b_SuaGoi TO fitlife_b;
GRANT EXECUTE ON dbo.b_SapHetHan TO fitlife_b;
GRANT EXECUTE ON dbo.b_LauChuaQuayLai TO fitlife_b;
GRANT EXECUTE ON dbo.b_ThongKeHang TO fitlife_b;
GO
