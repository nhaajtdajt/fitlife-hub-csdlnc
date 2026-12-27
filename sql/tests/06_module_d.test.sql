-- Kiểm thử module D trên bảng và thủ tục thật của A, B. Chạy từ thư mục gốc, database TRỐNG tên FitLife_D_Test*:
--   sqlcmd -S <server> -E -d FitLife_D_Test -f 65001 -I -b -i sql/tests/06_module_d.test.sql
:ON ERROR EXIT
IF DB_NAME() NOT LIKE N'FitLife[_]D[_]Test%' THROW 51090, N'Chỉ chạy trên database FitLife_D_Test*', 1;
GO
:r sql/01_tables_a.sql
GO
:r sql/01_tables_b.sql
GO
:r sql/01_tables_d.sql
GO
:r sql/02_procs_b.sql
GO
:r sql/02_procs_d.sql
GO
-- Bảng tạm của C cho báo cáo lấp đầy.
CREATE TABLE dbo.CHECK_IN (MaCI BIGINT IDENTITY PRIMARY KEY, MaCN INT NOT NULL, ThoiGianVao DATETIME2(0) NOT NULL, ThoiGianRa DATETIME2(0) NULL);
GO
:r sql/03_reports_d.sql
GO
:r sql/04_optimize_d.sql
GO
CREATE TABLE dbo.KQ (Id INT IDENTITY PRIMARY KEY, Ten NVARCHAR(200), Mong NVARCHAR(400), Ra NVARCHAR(400));
GO
CREATE PROCEDURE dbo.t_Loi @Ten NVARCHAR(200), @Sql NVARCHAR(MAX), @Ma INT AS
BEGIN
    DECLARE @ra INT = 0;
    BEGIN TRY EXEC sys.sp_executesql @Sql; END TRY
    BEGIN CATCH SET @ra = ERROR_NUMBER(); IF @@TRANCOUNT > 0 ROLLBACK; END CATCH;
    INSERT dbo.KQ VALUES (@Ten, @Ma, @ra);
END;
GO
SET NOCOUNT ON;
DECLARE @nay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME()), @ra NVARCHAR(400);
INSERT dbo.CHI_NHANH VALUES (N'CN1', N'x', '0900000000', '06:00', '22:00', 2), (N'CN2', N'x', '0900000000', '06:00', '22:00', 100);
INSERT dbo.NHAN_VIEN VALUES (N'A', '0900000001', N'Lễ tân', 1, 0), (N'B', '0900000002', N'Lễ tân', 2, 0), (N'Nghỉ', '0900000003', N'Lễ tân', NULL, 0), (N'Lịch sử lệch', '0900000004', N'Lễ tân', 1, 0);
INSERT dbo.LICH_SU_CONG_TAC VALUES (1, 1, '20200101', @nay), (2, 2, '20200101', NULL), (3, 1, '20200101', '20210101'), (4, 2, '20200101', NULL);
INSERT dbo.HOI_VIEN (HoTen, SDT, CCCD, GioiTinh, NgaySinh, NgayDangKy, MaCN) VALUES (N'Lan', '0911111111', '012345678901', N'Nữ', '20000101', '20260101', 1);
EXEC dbo.b_ThemGoi N'Gym 1 tháng', N'Gym', 550000, 1;     -- 1
EXEC dbo.d_SanPham NULL, N'Bình nước', 85000, 1;          -- 2
EXEC dbo.d_SanPham NULL, N'Thảm yoga', 320000, 1;         -- 3

-- Danh mục và kho
EXEC dbo.t_Loi N'Sản phẩm giá 0', N'EXEC dbo.d_SanPham NULL, N''X'', 0, 1', 51011;
EXEC dbo.t_Loi N'Không sửa được gói của B', N'EXEC dbo.d_SanPham 1, N''X'', 1, 1', 51012;
EXEC dbo.t_Loi N'Mở bán gói Gym trong kho', N'EXEC dbo.d_Kho 1, 1, ''open'', 5', 51013;
EXEC dbo.t_Loi N'Ghi thẳng tồn kho cho gói (R26)', N'INSERT dbo.TON_KHO VALUES (1, 1, 5)', 51001;
EXEC dbo.d_Kho 1, 2, 'open', 3;
EXEC dbo.t_Loi N'Mở bán hai lần', N'EXEC dbo.d_Kho 1, 2, ''open'', 3', 2627;
EXEC dbo.t_Loi N'Ngừng bán khi còn hàng', N'EXEC dbo.d_Kho 1, 2, ''close'', 0', 51013;
EXEC dbo.t_Loi N'Xóa thẳng dòng còn hàng', N'DELETE dbo.TON_KHO', 51002;
EXEC dbo.t_Loi N'Điều chỉnh quá tồn', N'EXEC dbo.d_Kho 1, 2, ''adjust'', -4', 51013;
EXEC dbo.t_Loi N'Tác vụ lạ', N'EXEC dbo.d_Kho 1, 2, ''xoa'', 1', 51013;
EXEC dbo.d_Kho 1, 2, 'adjust', 2;
SELECT @ra = SoLuongTon FROM dbo.TON_KHO WHERE MaCN = 1 AND MaHM = 2;
INSERT dbo.KQ VALUES (N'Nhập thêm hàng', N'5', @ra);

-- Hóa đơn hỗn hợp: 85.000 + 2 x 550.000 - 50.000 (ví dụ D1)
DECLARE @m UNIQUEIDENTIFIER = NEWID(), @g NVARCHAR(MAX) = N'[{"MaHM":2,"SoLuong":1,"DonGia":85000},{"MaHM":1,"SoLuong":2,"DonGia":550000}]';
EXEC dbo.d_ThanhToan @m, 1, 1, 50000, N'Thẻ', @g;
SELECT @ra = CONCAT(MaCN, '|', TongTien, '|', (SELECT COUNT(*) FROM dbo.CHI_TIET_HOA_DON), '|', (SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaCN = 1 AND MaHM = 2), '|',
    (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN), '|', (SELECT DiemTichLuy FROM dbo.HOI_VIEN)) FROM dbo.HOA_DON;
INSERT dbo.KQ VALUES (N'Hóa đơn hỗn hợp: chi nhánh, tiền, dòng, tồn, gói, điểm', N'1|1135000|2|4|2|11', @ra);
EXEC dbo.d_ThanhToan @m, 1, 1, 50000, N'Thẻ', @g;
SELECT @ra = CONCAT((SELECT COUNT(*) FROM dbo.HOA_DON), '|', (SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaCN = 1 AND MaHM = 2), '|', (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN));
INSERT dbo.KQ VALUES (N'Gửi lại cùng yêu cầu không bán lần hai', N'1|4|2', @ra);
DECLARE @s NVARCHAR(MAX) = CONCAT(N'EXEC dbo.d_ThanhToan ''', @m, N''', 1, 1, 0, N''Thẻ'', N''', @g, N'''');
EXEC dbo.t_Loi N'Cùng mã yêu cầu, khác nội dung', @s, 51004;
DECLARE @t TABLE (Ten NVARCHAR(100), Ts NVARCHAR(400), Ma INT);
INSERT @t VALUES (N'Giỏ trống', N'1, 1, 0, N''Thẻ'', N''[]''', 51003),
 (N'Số lượng 0', N'1, 1, 0, N''Thẻ'', N''[{"MaHM":2,"SoLuong":0,"DonGia":85000}]''', 547),
 (N'Nhân viên đã nghỉ', N'3, 1, 0, N''Thẻ'', N''[{"MaHM":2,"SoLuong":1,"DonGia":85000}]''', 51005),
 (N'Chi nhánh lệch lịch sử công tác (R25)', N'4, 1, 0, N''Thẻ'', N''[{"MaHM":2,"SoLuong":1,"DonGia":85000}]''', 51005),
 (N'Hội viên không có', N'1, 9, 0, N''Thẻ'', N''[{"MaHM":2,"SoLuong":1,"DonGia":85000}]''', 51006),
 (N'Giá đã đổi', N'1, 1, 0, N''Thẻ'', N''[{"MaHM":2,"SoLuong":1,"DonGia":1}]''', 51007),
 (N'Giảm giá lớn hơn tạm tính', N'1, 1, 85001, N''Thẻ'', N''[{"MaHM":2,"SoLuong":1,"DonGia":85000}]''', 51008),
 (N'Giảm giá âm', N'1, 1, -1, N''Thẻ'', N''[{"MaHM":2,"SoLuong":1,"DonGia":85000}]''', 51008),
 (N'Bán quá tồn', N'1, 1, 0, N''Thẻ'', N''[{"MaHM":2,"SoLuong":5,"DonGia":85000}]''', 51009),
 (N'Sản phẩm chưa mở bán tại chi nhánh', N'1, 1, 0, N''Thẻ'', N''[{"MaHM":3,"SoLuong":1,"DonGia":320000}]''', 51009),
 (N'Hình thức thanh toán lạ', N'1, 1, 0, N''Bitcoin'', N''[{"MaHM":2,"SoLuong":1,"DonGia":85000}]''', 547);
DECLARE @ten NVARCHAR(100), @ts NVARCHAR(400), @ma INT;
DECLARE c CURSOR LOCAL FOR SELECT * FROM @t; OPEN c; FETCH c INTO @ten, @ts, @ma;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @s = N'DECLARE @k UNIQUEIDENTIFIER = NEWID(); EXEC dbo.d_ThanhToan @k, ' + @ts; EXEC dbo.t_Loi @ten, @s, @ma;
    FETCH c INTO @ten, @ts, @ma;
END;
SELECT @ra = CONCAT((SELECT COUNT(*) FROM dbo.HOA_DON), '|', (SELECT COUNT(*) FROM dbo.CHI_TIET_HOA_DON), '|', (SELECT SoLuongTon FROM dbo.TON_KHO WHERE MaCN = 1 AND MaHM = 2), '|', (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN));
INSERT dbo.KQ VALUES (N'Mọi hóa đơn lỗi không để lại gì', N'1|2|4|2', @ra);

-- Báo cáo
SELECT @ra = CONCAT((SELECT SUM(ThucThu) FROM dbo.d_TheoNgay WITH (NOEXPAND)), '|', (SELECT SUM(TongTien) FROM dbo.HOA_DON));
INSERT dbo.KQ VALUES (N'Bảng tổng hợp khớp bảng gốc', N'1135000|1135000', @ra);
INSERT dbo.CHECK_IN (MaCN, ThoiGianVao, ThoiGianRa) VALUES (1, '2026-10-01T09:00:00', '2026-10-01T10:00:00'), (1, '2026-10-01T09:30:00', '2026-10-01T10:30:00'),
    (1, '2026-10-01T08:00:00', '2026-10-01T09:00:00'), (1, '2026-10-01T09:59:00', NULL), (1, '2026-09-30T23:30:00', '2026-10-01T00:30:00');
DECLARE @l TABLE (MaCN INT, Gio INT, SoNguoi INT, SucChua INT, TyLe DECIMAL(15, 2));
INSERT @l EXEC dbo.d_LapDay '20261001', 1;
SELECT @ra = CONCAT(COUNT(*), '|', STRING_AGG(IIF(Gio IN (0, 1, 8, 9, 10, 11), CONCAT(Gio, 'h:', SoNguoi, ':', TyLe), NULL), ',') WITHIN GROUP (ORDER BY Gio)) FROM @l;
INSERT dbo.KQ VALUES (N'Lấp đầy tại mốc giờ: vào tính, ra không tính, vượt 100% được', N'24|0h:1:50.00,1h:0:0.00,8h:1:50.00,9h:1:50.00,10h:2:100.00,11h:1:50.00', @ra);
DECLARE @k TABLE (Ky DATE, MaCN INT, ThucThu BIGINT, SoDon BIGINT);
DECLARE @dn DATE = DATEFROMPARTS(YEAR(@nay), 1, 1);
INSERT @k EXEC dbo.d_DoanhThuTheoKy @dn, @nay, 'quy';
SELECT @ra = STRING_AGG(CONCAT(IIF(Ky = DATETRUNC(QUARTER, @nay), 'dung quy', 'sai quy'), '|', MaCN, '|', ThucThu, '|', SoDon), ',') FROM @k;
INSERT dbo.KQ VALUES (N'Doanh thu theo quý', N'dung quy|1|1135000|1', @ra);
EXEC dbo.t_Loi N'Kỳ báo cáo lạ', N'EXEC dbo.d_DoanhThuTheoKy ''20261001'', ''20261002'', ''tuan''', 51014;
EXEC dbo.t_Loi N'Khoảng ngày ngược', N'EXEC dbo.d_DoanhThu ''20261002'', ''20261001''', 51014;
-- Quyền (R24)
CREATE USER t_App WITHOUT LOGIN; ALTER ROLE fitlife_d ADD MEMBER t_App; GRANT EXECUTE ON dbo.t_Loi TO t_App;
EXECUTE AS USER = 't_App';
EXEC dbo.t_Loi N'Ứng dụng sửa hóa đơn bị chặn', N'UPDATE dbo.HOA_DON SET TongTien = 0', 229;
EXEC dbo.t_Loi N'Ứng dụng thanh toán được qua thủ tục', N'DECLARE @k UNIQUEIDENTIFIER = NEWID(); EXEC dbo.d_ThanhToan @k, 1, 1, 0, N''Thẻ'', N''[{"MaHM":2,"SoLuong":1,"DonGia":85000}]''', 0;
REVERT;
SELECT CASE WHEN ISNULL(Mong, '') = ISNULL(Ra, '') THEN 'DAT' ELSE 'SAI' END AS KetQua, Ten, Mong, Ra FROM dbo.KQ ORDER BY Id;
IF EXISTS (SELECT 1 FROM dbo.KQ WHERE ISNULL(Mong, '') <> ISNULL(Ra, '')) THROW 51091, N'Có ca kiểm thử sai', 1;
SELECT COUNT(*) AS SoCaDat FROM dbo.KQ;
GO
