-- Kiểm thử thủ tục quản lý của module A trên bốn module đã ghép. Chạy từ thư mục gốc, database TRỐNG tên FitLife_A_Test*:
--   sqlcmd -S <server> -E -d FitLife_A_Test -f 65001 -I -b -i sql/tests/09_admin_a.test.sql
:ON ERROR EXIT
IF DB_NAME() NOT LIKE N'FitLife[_]A[_]Test%' THROW 51890, N'Chỉ chạy trên database FitLife_A_Test*', 1;
GO
:r sql/install_gd2.sql
GO
CREATE TABLE dbo.t_KQ (Id INT IDENTITY PRIMARY KEY, Ten NVARCHAR(200), Mong NVARCHAR(400), Ra NVARCHAR(400));
GO
CREATE PROCEDURE dbo.t_Loi @Ten NVARCHAR(200), @Sql NVARCHAR(MAX), @Ma INT AS
BEGIN
    DECLARE @ra INT = 0;
    BEGIN TRY EXEC sys.sp_executesql @Sql; END TRY BEGIN CATCH SET @ra = ERROR_NUMBER(); IF @@TRANCOUNT > 0 ROLLBACK; END CATCH;
    INSERT dbo.t_KQ VALUES (@Ten, @Ma, @ra);
END;
GO
SET NOCOUNT ON;
DECLARE @nay DATE = dbo.C_Now(), @mai DATE, @ra NVARCHAR(400); SET @mai = DATEADD(DAY, 1, @nay);
EXEC dbo.a_LuuChiNhanh NULL, N'CN 1', N'x', '0280000001', '06:00', '22:00', 100;
EXEC dbo.a_LuuChiNhanh NULL, N'CN 2', N'x', '0280000002', '06:00', '22:00', 100;
INSERT dbo.HOA_HONG_CHI_NHANH (MaCN, NgayBatDau, MucHoaHongMoiBuoi) VALUES (1, '20260101', 100000);
EXEC dbo.a_TiepNhanNhanVien N' PT Một ', '0900000001', N'PT', 9000000, 1;
EXEC dbo.a_TiepNhanNhanVien N'Lễ tân', '0900000002', N'Lễ tân', 7000000, 1;
SELECT @ra = CONCAT(n.HoTen, '|', n.MaCNHienTai, '|', IIF(l.NgayBatDau = @nay AND l.NgayKetThuc IS NULL, 'mo', 'sai')) FROM dbo.NHAN_VIEN n JOIN dbo.LICH_SU_CONG_TAC l ON l.MaNV = n.MaNV WHERE n.MaNV = 1;
INSERT dbo.t_KQ VALUES (N'Tiếp nhận tạo giai đoạn công tác từ hôm nay', N'PT Một|1|mo', @ra);
EXEC dbo.t_Loi N'Tiếp nhận sai số điện thoại', N'EXEC dbo.a_TiepNhanNhanVien N''A'', ''12'', N''PT'', 1, 1', 51212;
EXEC dbo.t_Loi N'Tiếp nhận sai chức vụ không để lại nhân viên', N'EXEC dbo.a_TiepNhanNhanVien N''A'', ''0900000009'', N''Bảo vệ'', 1, 1', 547;
SELECT @ra = COUNT(*) FROM dbo.NHAN_VIEN; INSERT dbo.t_KQ VALUES (N'Số nhân viên sau lần lỗi', N'2', @ra);
EXEC dbo.t_Loi N'Cập nhật lương âm', N'EXEC dbo.a_CapNhatNhanVien 1, N''A'', ''0900000001'', -1', 51212;
EXEC dbo.a_CapNhatNhanVien 1, N'PT Một', '0900000003', 9500000;
SELECT @ra = CONCAT(SDT, '|', LuongCoBan) FROM dbo.NHAN_VIEN WHERE MaNV = 1; INSERT dbo.t_KQ VALUES (N'Cập nhật hồ sơ và lương', N'0900000003|9500000', @ra);
-- Lịch PT ngày mai lúc 20h
INSERT dbo.HOI_VIEN (HoTen, SDT, CCCD, GioiTinh, NgaySinh, NgayDangKy, MaCN) VALUES (N'H', '0911111111', '012345678901', N'Nam', '20000101', '20260101', 1);
EXEC dbo.b_ThemGoi N'PT', N'PT', 1, 3, 12;
INSERT dbo.GOI_HOI_VIEN (MaHV, MaHM, NgayKichHoat, NgayHetHan, SoBuoiConLai) VALUES (1, 1, @nay, DATEADD(MONTH, 2, @nay), 12);
EXEC dbo.C_Dat 1, 1, 1, @mai, '20:00';
EXEC dbo.t_Loi N'Đóng cửa sớm hơn lịch đã đặt', N'EXEC dbo.a_LuuChiNhanh 1, N''CN 1'', N''x'', ''0280000001'', ''06:00'', ''20:30'', 100', 51211;
EXEC dbo.t_Loi N'Đóng cửa đúng lúc lịch kết thúc thì được', N'EXEC dbo.a_LuuChiNhanh 1, N''CN 1'', N''x'', ''0280000001'', ''06:00'', ''21:00'', 100', 0;
EXEC dbo.t_Loi N'Nghỉ việc khi còn lịch', N'EXEC dbo.a_NghiViec 1', 51208;
EXEC dbo.t_Loi N'Điều chuyển khi còn lịch', N'EXEC dbo.a_DieuChuyenPT 1, 2', 51208;
EXEC dbo.t_Loi N'Lễ tân cũng điều chuyển được', N'EXEC dbo.a_DieuChuyenPT 2, 2', 0;
EXEC dbo.t_Loi N'Nghỉ việc khi đang chờ điều chuyển', N'EXEC dbo.a_NghiViec 2', 51205;
UPDATE dbo.LICH_HEN_PT SET TrangThai = 1;
EXEC dbo.t_Loi N'Hủy lịch rồi thì nghỉ được', N'EXEC dbo.a_NghiViec 1', 0;
EXEC dbo.t_Loi N'Nghỉ hai lần', N'EXEC dbo.a_NghiViec 1', 51213;
EXEC dbo.t_Loi N'PT nghỉ từ mai thì không đặt lịch ngày mai được', N'DECLARE @m DATE = DATEADD(DAY, 1, dbo.C_Now()); EXEC dbo.C_Dat 1, 1, 1, @m, ''10:00''', 51012;
-- Mức hoa hồng
EXEC dbo.a_DoiMucHoaHong 1, 120000;
SELECT @ra = STRING_AGG(CONCAT(MucHoaHongMoiBuoi, ':', IIF(NgayBatDau = @mai, 'mai', 'cu'), ':', IIF(NgayKetThuc = @nay, 'dong', IIF(NgayKetThuc IS NULL, 'mo', 'sai'))), ',') WITHIN GROUP (ORDER BY NgayBatDau) FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN = 1;
INSERT dbo.t_KQ VALUES (N'Mức mới từ ngày mai, mức cũ hết hôm nay', N'100000:cu:dong,120000:mai:mo', @ra);
EXEC dbo.t_Loi N'Đổi mức khi đã có mức chờ', N'EXEC dbo.a_DoiMucHoaHong 1, 130000', 51215;
EXEC dbo.t_Loi N'Chi nhánh chưa có mức: đặt mức đầu tiên', N'EXEC dbo.a_DoiMucHoaHong 2, 90000', 0;
EXEC dbo.t_Loi N'Chi nhánh không tồn tại', N'EXEC dbo.a_DoiMucHoaHong 99, 90000', 51203;
SELECT CASE WHEN Mong = Ra THEN 'DAT' ELSE 'SAI' END AS KetQua, Ten, Mong, Ra FROM dbo.t_KQ ORDER BY Id;
IF EXISTS (SELECT 1 FROM dbo.t_KQ WHERE Mong <> ISNULL(Ra, '')) THROW 51891, N'Có ca kiểm thử sai', 1;
GO
