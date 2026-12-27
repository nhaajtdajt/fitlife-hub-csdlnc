-- Kiểm thử hồi quy khi ghép C với A, B, D: job hoàn thành lịch, giờ mở cửa, múi giờ. Bộ thử đầy đủ của C: sql/tests/c/run.py.
-- Chạy từ thư mục gốc, database TRỐNG tên FitLife_C_Test* (máy chủ đặt múi giờ nào cũng được):
--   sqlcmd -S <server> -E -d FitLife_C_Test -f 65001 -I -b -t 60 -i sql/tests/08_module_c.test.sql
:ON ERROR EXIT
IF DB_NAME() NOT LIKE N'FitLife[_]C[_]Test%' THROW 51890, N'Chỉ chạy trên database FitLife_C_Test*', 1;
GO
:r sql/install_gd2.sql
GO
SET NOCOUNT ON;
CREATE TABLE dbo.t_KQ (Id INT IDENTITY PRIMARY KEY, Ten NVARCHAR(200), Mong NVARCHAR(400), Ra NVARCHAR(400));
-- goc rỗng: đồng hồ đứng yên tại t; có goc: đồng hồ chạy tiếp từ t.
CREATE TABLE dbo.t_DongHo (t DATETIME2(3) NOT NULL, goc DATETIME2(3) NULL);
INSERT dbo.CHI_NHANH VALUES (N'CN', N'x', '0900000000', '06:00', '22:00', 50);
INSERT dbo.NHAN_VIEN VALUES (N'PT 1', '0900000001', N'PT', 1, 0), (N'PT 2', '0900000002', N'PT', 1, 0), (N'Lễ tân', '0900000003', N'Lễ tân', 1, 0);
INSERT dbo.LICH_SU_CONG_TAC VALUES (1, 1, '20200101', NULL), (2, 1, '20200101', NULL), (3, 1, '20200101', NULL);
INSERT dbo.HOI_VIEN (HoTen, SDT, CCCD, GioiTinh, NgaySinh, NgayDangKy, MaCN) VALUES
    (N'A', '0911111111', '012345678901', N'Nam', '20000101', '20260101', 1), (N'B', '0911111112', '012345678902', N'Nam', '20000101', '20260101', 1);
EXEC dbo.b_ThemGoi N'Gym', N'Gym', 600000, 1;
EXEC dbo.b_ThemGoi N'PT', N'PT', 4800000, 3, 12;
INSERT dbo.GOI_HOI_VIEN (MaHV, MaHM, NgayKichHoat, NgayHetHan, SoBuoiConLai) VALUES
    (1, 1, '20261201', '20270331', NULL), (1, 2, '20261201', '20270331', 12), (2, 2, '20261201', '20270331', 12);
GO
-- 1. Múi giờ: mua hàng phải ghi giờ Việt Nam, gói bắt đầu đúng ngày Việt Nam.
DECLARE @k UNIQUEIDENTIFIER = NEWID(), @ra NVARCHAR(400);
EXEC dbo.d_ThanhToan @k, 3, 2, 0, N'Thẻ', N'[{"MaHM":1,"SoLuong":1,"DonGia":600000}]';
SELECT @ra = CONCAT(IIF(ABS(DATEDIFF(SECOND, h.NgayLap, dbo.C_Now())) < 60, 'dung gio', 'lech gio'), '|',
    IIF(g.NgayKichHoat = CONVERT(DATE, h.NgayLap), 'dung ngay', 'lech ngay'))
FROM dbo.HOA_DON h JOIN dbo.GOI_HOI_VIEN g ON g.MaHV = h.MaHV AND g.MaHM = 1;
INSERT dbo.t_KQ VALUES (N'Hóa đơn và gói theo giờ Việt Nam, cùng giờ với module C', N'dung gio|dung ngay', @ra);
GO
INSERT dbo.t_DongHo VALUES ('2026-12-15T08:00:00', NULL);
GO
ALTER FUNCTION dbo.C_Now() RETURNS DATETIME2(3) AS
BEGIN RETURN (SELECT IIF(goc IS NULL, t, DATEADD(MILLISECOND, DATEDIFF(MILLISECOND, goc, SYSUTCDATETIME()), t)) FROM dbo.t_DongHo); END;
GO
-- 2. Giờ mở cửa: 06:00 vào được, 05:59 và đúng 22:00 thì không.
DECLARE @g TABLE (Gio TIME(0), Mong INT); INSERT @g VALUES ('05:59:59', 51022), ('06:00', 0), ('21:59:59', 0), ('22:00', 51022), ('22:05', 51022);
DECLARE @gio TIME(0), @mong INT, @loi INT;
DECLARE c CURSOR LOCAL FOR SELECT * FROM @g; OPEN c; FETCH c INTO @gio, @mong;
WHILE @@FETCH_STATUS = 0
BEGIN
    UPDATE dbo.t_DongHo SET t = CONVERT(DATETIME2(3), CONCAT('2026-12-15T', @gio)); SET @loi = 0;
    BEGIN TRY EXEC dbo.C_Vao 1, 1, N'Cổng'; END TRY BEGIN CATCH SET @loi = ERROR_NUMBER(); IF @@TRANCOUNT > 0 ROLLBACK; END CATCH;
    INSERT dbo.t_KQ VALUES (CONCAT(N'Quét vào lúc ', @gio), @mong, @loi); FETCH c INTO @gio, @mong;
END;
UPDATE dbo.t_DongHo SET t = '2026-12-15T22:01:00'; EXEC dbo.C_DongPhienQuaHan;
INSERT dbo.t_KQ SELECT N'Job đóng hết phiên sau giờ đóng cửa', N'0', COUNT(*) FROM dbo.CHECK_IN WHERE ThoiGianRa IS NULL;
GO
-- 3. Lịch lỗi không chặn lịch của người khác, và được làm lại khi dữ liệu đã sửa.
UPDATE dbo.t_DongHo SET t = '2026-12-16T08:00:00';
EXEC dbo.C_Dat 1, 1, 1, '20261216', '10:00'; EXEC dbo.C_Dat 2, 2, 1, '20261216', '11:00';
UPDATE dbo.GOI_HOI_VIEN SET SoBuoiConLai = 0 WHERE MaGHV = 2;
UPDATE dbo.t_DongHo SET t = '2026-12-16T12:00:00';
EXEC dbo.C_HoanThanh;
INSERT dbo.t_KQ SELECT N'Lịch 10h lỗi giữ nguyên, lịch 11h vẫn hoàn thành và trừ buổi', N'0:0,2:11', (SELECT STRING_AGG(CONCAT(TrangThai, ':', g.SoBuoiConLai), ',') WITHIN GROUP (ORDER BY MaLH) FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV = l.MaGHV);
UPDATE dbo.GOI_HOI_VIEN SET SoBuoiConLai = 12 WHERE MaGHV = 2;
EXEC dbo.C_HoanThanh;
INSERT dbo.t_KQ SELECT N'Sửa số buổi rồi chạy lại, lịch cũ không bị trừ lần hai', N'2:11,2:11', (SELECT STRING_AGG(CONCAT(TrangThai, ':', g.SoBuoiConLai), ',') WITHIN GROUP (ORDER BY MaLH) FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV = l.MaGHV);
GO
-- 4. Job đang chạy thì sang tháng mới: lịch thứ nhất giữ job 3 giây qua nửa đêm, lịch thứ hai không được làm job lặp mãi.
UPDATE dbo.t_DongHo SET t = '2026-12-31T08:00:00';
EXEC dbo.C_Dat 1, 1, 1, '20261231', '20:00'; EXEC dbo.C_Dat 2, 2, 1, '20261231', '21:00';
GO
CREATE TRIGGER dbo.t_Cham ON dbo.LICH_HEN_PT AFTER UPDATE AS IF EXISTS (SELECT 1 FROM inserted) WAITFOR DELAY '00:00:03';
GO
UPDATE dbo.t_DongHo SET t = '2026-12-31T23:59:58', goc = SYSUTCDATETIME();
EXEC dbo.C_HoanThanh;
INSERT dbo.t_KQ SELECT N'Job vắt qua cuối tháng tự dừng, lịch sang tháng mới để nguyên', N'2,0',
    STRING_AGG(TrangThai, ',') WITHIN GROUP (ORDER BY MaLH) FROM dbo.LICH_HEN_PT WHERE NgayTap = '20261231';
GO
SELECT CASE WHEN Mong = Ra THEN 'DAT' ELSE 'SAI' END AS KetQua, Ten, Mong, Ra FROM dbo.t_KQ ORDER BY Id;
IF EXISTS (SELECT 1 FROM dbo.t_KQ WHERE Mong <> ISNULL(Ra, '')) OR (SELECT COUNT(*) FROM dbo.t_KQ) <> 10 THROW 51891, N'Có ca kiểm thử sai hoặc thiếu', 1;
GO
