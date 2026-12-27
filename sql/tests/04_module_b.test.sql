-- Kiểm thử module B, ghép với thủ tục thanh toán thật của module D.
-- Chạy từ thư mục gốc, trên database TRỐNG tên FitLife_B_Test*, D = thư mục chứa script của module D:
--   sqlcmd -S <server> -E -d FitLife_B_Test -f 65001 -I -b -v D="sql" -i sql/tests/04_module_b.test.sql
:ON ERROR EXIT
IF DB_NAME() NOT LIKE N'FitLife[_]B[_]Test%' THROW 51490, N'Chỉ chạy trên database FitLife_B_Test*', 1;
GO
:r sql/01_tables_a.sql
GO
:r sql/01_tables_b.sql
GO
:r $(D)/01_tables_d.sql
GO
:r sql/02_procs_b.sql
GO
:r sql/03_indexes_b.sql
GO
:r $(D)/02_procs_d.sql
GO
-- Bảng tạm của C, đủ cột cho b_LauChuaQuayLai.
CREATE TABLE dbo.CHECK_IN (MaCI BIGINT IDENTITY PRIMARY KEY, MaGHV INT NOT NULL REFERENCES dbo.GOI_HOI_VIEN,
    MaCN INT NOT NULL, ThoiGianVao DATETIME2(0) NOT NULL, ThoiGianRa DATETIME2(0) NULL);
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
-- Bán một giỏ hàng qua d_ThanhToan; giá lấy từ danh mục.
CREATE PROCEDURE dbo.t_Ban @MaHV INT, @Gio NVARCHAR(MAX), @GiamGia BIGINT = 0, @Ma UNIQUEIDENTIFIER = NULL AS
BEGIN
    DECLARE @g NVARCHAR(MAX) = (SELECT j.MaHM, j.SoLuong, h.Gia AS DonGia
        FROM OPENJSON(@Gio) WITH (MaHM INT, SoLuong INT) j JOIN dbo.HANG_MUC_CUNG_CAP h ON h.MaHM = j.MaHM FOR JSON PATH);
    DECLARE @m UNIQUEIDENTIFIER = ISNULL(@Ma, NEWID());
    EXEC dbo.d_ThanhToan @m, 1, @MaHV, @GiamGia, N'Tiền mặt', @g;
END;
GO
SET NOCOUNT ON;
DECLARE @nay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME()), @ra NVARCHAR(400);
INSERT dbo.CHI_NHANH VALUES (N'CN1', N'x', '0900000000', '06:00', '22:00', 100), (N'CN2', N'x', '0900000000', '06:00', '22:00', 100);
INSERT dbo.NHAN_VIEN VALUES (N'Lễ tân', '0900000001', N'Lễ tân', 1, 0), (N'Đã nghỉ', '0900000002', N'Lễ tân', NULL, 0);
INSERT dbo.LICH_SU_CONG_TAC VALUES (1, 1, '20200101', NULL);

-- Danh mục
EXEC dbo.b_ThemGoi N'Gym 1 tháng', N'Gym', 600000, 1;                  -- 1
EXEC dbo.b_ThemGoi N'Yoga 3 tháng', N'Yoga', 1950000, 3;               -- 2
EXEC dbo.b_ThemGoi N'PT 3 tháng 24 buổi', N'PT', 10000000, 3, 24;      -- 3
EXEC dbo.b_ThemGoi N'Vé Spa', N'Spa', 300000, NULL, 1;                 -- 4
EXEC dbo.b_ThemGoi N'Vé lượt', N'Vé lượt', 100000, NULL, 1;            -- 5
EXEC dbo.d_SanPham NULL, N'Whey', 1000000, 1;                          -- 6
EXEC dbo.d_Kho 1, 6, 'open', 5;
EXEC dbo.t_Loi N'Thêm gói loại Sản phẩm bị từ chối', N'EXEC dbo.b_ThemGoi N''X'', N''Sản phẩm'', 1', 51409;
EXEC dbo.t_Loi N'Gym 2 tháng bị CHECK từ chối', N'EXEC dbo.b_ThemGoi N''X'', N''Gym'', 1, 2', 547;
EXEC dbo.t_Loi N'PT thiếu số buổi bị CHECK từ chối', N'EXEC dbo.b_ThemGoi N''X'', N''PT'', 1, 3', 547;
EXEC dbo.t_Loi N'Không sửa được sản phẩm của D', N'EXEC dbo.b_SuaGoi 6, N''X'', 1, 1', 51410;

-- Hội viên
EXEC dbo.b_DangKyHoiVien N'  Chị Lan ', '0911111111', 'lan@x.vn', '012345678901', N'Nữ', '20000101', 1;
EXEC dbo.b_DangKyHoiVien N'Anh Bình', '0922222222', '', '012345678902', N'Nam', '19950101', 1;
EXEC dbo.b_DangKyHoiVien N'Chị Cúc', '0933333333', NULL, '012345678903', N'Nữ', '19950101', 1;
SELECT @ra = CONCAT(HoTen, '|', MaCN, '|', TongChiTieu, '|', DiemTichLuy, '|', RTRIM(Hang)) FROM dbo.HOI_VIEN WHERE MaHV = 1;
INSERT dbo.KQ VALUES (N'Đăng ký: chi nhánh của lễ tân, 0 đồng, 0 điểm, Silver', N'Chị Lan|1|0|0|Silver', @ra);
EXEC dbo.t_Loi N'Trùng CCCD', N'EXEC dbo.b_DangKyHoiVien N''A'',''0944444444'',NULL,''012345678901'',N''Nam'',''20000101'',1', 51405;
EXEC dbo.t_Loi N'Trùng SĐT', N'EXEC dbo.b_DangKyHoiVien N''A'',''0911111111'',NULL,''012345678909'',N''Nam'',''20000101'',1', 51406;
EXEC dbo.t_Loi N'SĐT 11 số không bị cắt lén', N'EXEC dbo.b_DangKyHoiVien N''A'',''09444444441'',NULL,''012345678909'',N''Nam'',''20000101'',1', 51403;
EXEC dbo.t_Loi N'CCCD 9 số', N'EXEC dbo.b_DangKyHoiVien N''A'',''0944444444'',NULL,''012345678'',N''Nam'',''20000101'',1', 51403;
EXEC dbo.t_Loi N'Ngày sinh tương lai', N'EXEC dbo.b_DangKyHoiVien N''A'',''0944444444'',NULL,''012345678909'',N''Nam'',''20990101'',1', 51403;
EXEC dbo.t_Loi N'Nhân viên đã nghỉ', N'EXEC dbo.b_DangKyHoiVien N''A'',''0944444444'',NULL,''012345678909'',N''Nam'',''20000101'',2', 51404;
EXEC dbo.b_CapNhatHoiVien 1, N'Chị Lan', '0911111112', 'lan@x.vn';
SELECT @ra = SDT FROM dbo.HOI_VIEN WHERE MaHV = 1;
INSERT dbo.KQ VALUES (N'Cập nhật số điện thoại', N'0911111112', @ra);
EXEC dbo.t_Loi N'Cập nhật trùng SĐT người khác', N'EXEC dbo.b_CapNhatHoiVien 1, N''Lan'', ''0922222222'', NULL', 51406;
EXEC dbo.t_Loi N'Cập nhật hội viên không có', N'EXEC dbo.b_CapNhatHoiVien 99, N''Lan'', ''0955555555'', NULL', 51407;
EXEC dbo.t_Loi N'Tra cứu bằng hai khóa', N'EXEC dbo.b_TraCuuHoiVien 1, ''0911111112''', 51408;

-- Mua gói, cộng điểm (Lan): 1 Gym + 3 vé Spa + 1 Whey = 2.500.000, giảm 50.000 -> 24 điểm
DECLARE @ma UNIQUEIDENTIFIER = NEWID();
EXEC dbo.t_Ban 1, N'[{"MaHM":1,"SoLuong":1},{"MaHM":4,"SoLuong":3},{"MaHM":6,"SoLuong":1}]', 50000, @ma;
SELECT @ra = CONCAT(TongChiTieu, '|', DiemTichLuy, '|', RTRIM(Hang)) FROM dbo.HOI_VIEN WHERE MaHV = 1;
INSERT dbo.KQ VALUES (N'Cộng chi tiêu và điểm sau giảm giá', N'2450000|24|Silver', @ra);
SELECT @ra = STRING_AGG(CONCAT(MaHM, ':', n), ',') WITHIN GROUP (ORDER BY MaHM) FROM (SELECT MaHM, COUNT(*) n FROM dbo.GOI_HOI_VIEN WHERE MaHV = 1 GROUP BY MaHM) x;
INSERT dbo.KQ VALUES (N'Số gói đúng số lượng, sản phẩm không tạo gói', N'1:1,4:3', @ra);
EXEC dbo.t_Ban 1, N'[{"MaHM":1,"SoLuong":1},{"MaHM":4,"SoLuong":3},{"MaHM":6,"SoLuong":1}]', 50000, @ma;
SELECT @ra = CONCAT(DiemTichLuy, '|', (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN WHERE MaHV = 1)) FROM dbo.HOI_VIEN WHERE MaHV = 1;
INSERT dbo.KQ VALUES (N'Gửi lại yêu cầu cũ không cộng thêm', N'24|4', @ra);

-- Đúng ngưỡng hạng (Bình)
EXEC dbo.t_Ban 2, N'[{"MaHM":3,"SoLuong":2}]', 1;
SELECT @ra = CONCAT(TongChiTieu, '|', DiemTichLuy, '|', RTRIM(Hang)) FROM dbo.HOI_VIEN WHERE MaHV = 2;
INSERT dbo.KQ VALUES (N'19.999.999 vẫn Silver', N'19999999|199|Silver', @ra);
EXEC dbo.t_Ban 2, N'[{"MaHM":5,"SoLuong":1}]', 99999;
SELECT @ra = CONCAT(TongChiTieu, '|', DiemTichLuy, '|', RTRIM(Hang)) FROM dbo.HOI_VIEN WHERE MaHV = 2;
INSERT dbo.KQ VALUES (N'Đúng 20.000.000 lên Gold, hóa đơn 1 đồng không có điểm', N'20000000|199|Gold', @ra);
EXEC dbo.t_Ban 2, N'[{"MaHM":3,"SoLuong":3}]', 0;
SELECT @ra = CONCAT(TongChiTieu, '|', DiemTichLuy, '|', RTRIM(Hang)) FROM dbo.HOI_VIEN WHERE MaHV = 2;
INSERT dbo.KQ VALUES (N'Đúng 50.000.000 lên Platinum', N'50000000|499|Platinum', @ra);

-- Hóa đơn lỗi không để lại gì
EXEC dbo.t_Loi N'Hết tồn kho: D từ chối', N'EXEC dbo.t_Ban 3, N''[{"MaHM":1,"SoLuong":1},{"MaHM":6,"SoLuong":99}]''', 51009;
SELECT @ra = CONCAT((SELECT COUNT(*) FROM dbo.HOA_DON WHERE MaHV = 3), '|', (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN WHERE MaHV = 3), '|', DiemTichLuy) FROM dbo.HOI_VIEN WHERE MaHV = 3;
INSERT dbo.KQ VALUES (N'D lỗi trước khi gọi B: không hóa đơn, không gói, không điểm', N'0|0|0', @ra);
-- Lỗi xảy ra ngay TRONG thủ tục của B, sau khi đã ghi hóa đơn và gói.
ALTER TABLE dbo.HOI_VIEN ADD CONSTRAINT CK_TAM CHECK (MaHV <> 3 OR DiemTichLuy = 0);
EXEC dbo.t_Loi N'B lỗi khi cộng điểm', N'EXEC dbo.t_Ban 3, N''[{"MaHM":1,"SoLuong":1}]''', 547;
ALTER TABLE dbo.HOI_VIEN DROP CONSTRAINT CK_TAM;
SELECT @ra = CONCAT((SELECT COUNT(*) FROM dbo.HOA_DON WHERE MaHV = 3), '|', (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN WHERE MaHV = 3), '|', DiemTichLuy) FROM dbo.HOI_VIEN WHERE MaHV = 3;
INSERT dbo.KQ VALUES (N'B lỗi giữa chừng: hoàn tác cả hóa đơn', N'0|0|0', @ra);
EXEC dbo.t_Loi N'Gọi ngoài giao dịch', N'EXEC dbo.sp_CapNhatDiemHang 1', 51400;
EXEC dbo.t_Loi N'Hóa đơn không tồn tại', N'BEGIN TRAN; EXEC dbo.sp_CapNhatDiemHang 999999', 51401;

-- Ngày hết hạn: hóa đơn ghi trực tiếp với ngày chọn trước, kể cả cuối tháng và năm nhuận
DECLARE @t TABLE (Ngay DATE, MaHM INT, Mong DATE);
INSERT @t VALUES ('20261112', 1, '20261211'), ('20260131', 1, '20260227'), ('20240131', 1, '20240228'),
    ('20261130', 2, '20270227'), ('20261112', 3, '20270211'), ('20261112', 4, '20261118'), ('20261112', 5, '20261118');
DECLARE @d DATE, @hm INT, @mong DATE, @hd BIGINT, @kq INT;
DECLARE c CURSOR LOCAL FOR SELECT Ngay, MaHM, Mong FROM @t; OPEN c; FETCH c INTO @d, @hm, @mong;
WHILE @@FETCH_STATUS = 0
BEGIN
    BEGIN TRAN;
    INSERT dbo.HOA_DON (MaHV, MaNV, MaCN, NgayLap, GiamGia, TongTien, HinhThucThanhToan, DauVanTay) VALUES (3, 1, 1, @d, 0, 0, N'Thẻ', 0x00);
    SET @hd = SCOPE_IDENTITY();
    INSERT dbo.CHI_TIET_HOA_DON VALUES (@hd, @hm, 1, 1);
    EXEC @kq = dbo.sp_CapNhatDiemHang @hd;
    SELECT TOP (1) @ra = CONCAT(@kq, '|', NgayHetHan, '|', SoBuoiConLai) FROM dbo.GOI_HOI_VIEN ORDER BY MaGHV DESC;
    ROLLBACK;
    INSERT dbo.KQ SELECT CONCAT(N'Hạn gói ', TenSanPham, N' mua ', @d), CONCAT('0|', @mong, '|', SoBuoiBanDau), @ra FROM dbo.HANG_MUC_CUNG_CAP WHERE MaHM = @hm;
    FETCH c INTO @d, @hm, @mong;
END;

-- Hóa đơn năm cũ xử lý muộn: có điểm, không cộng vào năm nay
BEGIN TRAN;
INSERT dbo.HOA_DON (MaHV, MaNV, MaCN, NgayLap, GiamGia, TongTien, HinhThucThanhToan, DauVanTay)
VALUES (3, 1, 1, DATEADD(SECOND, -1, CONVERT(DATETIME2(3), DATEFROMPARTS(YEAR(@nay), 1, 1))), 0, 30000000, N'Thẻ', 0x00);
SET @hd = SCOPE_IDENTITY(); EXEC dbo.sp_CapNhatDiemHang @hd;
COMMIT;
SELECT @ra = CONCAT(TongChiTieu, '|', DiemTichLuy, '|', RTRIM(Hang)) FROM dbo.HOI_VIEN WHERE MaHV = 3;
INSERT dbo.KQ VALUES (N'Hóa đơn 31/12 xử lý sang năm mới', N'0|300|Silver', @ra);

-- Job đầu năm: số cũ còn sót được tính lại, điểm giữ nguyên, chạy lại không đổi
UPDATE dbo.HOI_VIEN SET TongChiTieu = 60000000, Hang = 'Platinum' WHERE MaHV IN (1, 3);
EXEC dbo.b_ResetHangDauNam;
SELECT @ra = STRING_AGG(CONCAT(TongChiTieu, ':', DiemTichLuy, ':', RTRIM(Hang)), ',') WITHIN GROUP (ORDER BY MaHV) FROM dbo.HOI_VIEN;
INSERT dbo.KQ VALUES (N'Job đầu năm tính lại đúng', N'2450000:24:Silver,50000000:499:Platinum,0:300:Silver', @ra);
EXEC dbo.b_ResetHangDauNam;
SELECT @ra = STRING_AGG(CONCAT(TongChiTieu, ':', DiemTichLuy, ':', RTRIM(Hang)), ',') WITHIN GROUP (ORDER BY MaHV) FROM dbo.HOI_VIEN;
INSERT dbo.KQ VALUES (N'Job chạy lại cho cùng kết quả', N'2450000:24:Silver,50000000:499:Platinum,0:300:Silver', @ra);

-- Sửa giá không đổi gói đã bán; gói ngừng bán không mua được
EXEC dbo.b_SuaGoi 1, N'Gym 1 tháng', 700000, 0;
EXEC dbo.t_Loi N'Mua gói đã ngừng kinh doanh', N'EXEC dbo.t_Ban 3, N''[{"MaHM":1,"SoLuong":1}]''', 51007;

-- Tra cứu, sắp hết hạn, lâu chưa quay lại, thống kê
DECLARE @hv TABLE (MaHV INT, HoTen NVARCHAR(100), SDT CHAR(10), NgayHetHan DATE);
DECLARE @lau TABLE (MaHV INT, HoTen NVARCHAR(100), SDT CHAR(10));
DECLARE @hang TABLE (Hang VARCHAR(10), SoHoiVien INT, TyLe DECIMAL(5, 2));
-- Lan: gói còn 7 ngày. Bình: còn 7 ngày nhưng có gói khác dài hơn. Cúc: còn 8 ngày.
DELETE dbo.GOI_HOI_VIEN;
INSERT dbo.GOI_HOI_VIEN (MaHV, MaHM, NgayKichHoat, NgayHetHan, SoBuoiConLai) VALUES
    (1, 1, DATEADD(DAY, -20, @nay), DATEADD(DAY, 7, @nay), NULL), (2, 1, DATEADD(DAY, -20, @nay), DATEADD(DAY, 7, @nay), NULL),
    (2, 2, DATEADD(DAY, -20, @nay), DATEADD(DAY, 60, @nay), NULL), (3, 1, DATEADD(DAY, -20, @nay), DATEADD(DAY, 8, @nay), NULL);
INSERT @hv EXEC dbo.b_SapHetHan 1;
SELECT @ra = STRING_AGG(CONVERT(NVARCHAR(20), MaHV), ',') FROM @hv;
INSERT dbo.KQ VALUES (N'Sắp hết hạn trong 7 ngày', N'1', @ra);
INSERT dbo.CHECK_IN (MaGHV, MaCN, ThoiGianVao)
SELECT MaGHV, 1, DATEADD(DAY, CASE MaHV WHEN 1 THEN -30 ELSE -31 END, CONVERT(DATETIME2(0), @nay)) FROM dbo.GOI_HOI_VIEN WHERE MaHM = 1 AND MaHV IN (1, 2);
INSERT @lau EXEC dbo.b_LauChuaQuayLai 1;
SELECT @ra = STRING_AGG(CONVERT(NVARCHAR(20), MaHV), ',') WITHIN GROUP (ORDER BY MaHV) FROM @lau;
INSERT dbo.KQ VALUES (N'Lâu chưa quay lại 30 ngày', N'2,3', @ra);
INSERT @hang EXEC dbo.b_ThongKeHang;
SELECT @ra = STRING_AGG(CONCAT(Hang, ':', SoHoiVien, ':', TyLe), ',') FROM @hang;
INSERT dbo.KQ VALUES (N'Phân bổ hạng, hạng không có ai vẫn hiện', N'Silver:2:66.67,Gold:0:0.00,Platinum:1:33.33', @ra);
GO
-- Gói đã hết buổi hoặc hết hạn không hiện khi tra cứu (chạy riêng vì thủ tục trả hai kết quả).
SET NOCOUNT ON;
DECLARE @nay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME());
INSERT dbo.GOI_HOI_VIEN (MaHV, MaHM, NgayKichHoat, NgayHetHan, SoBuoiConLai) VALUES
    (1, 4, @nay, DATEADD(DAY, 6, @nay), 0), (1, 1, DATEADD(DAY, -40, @nay), DATEADD(DAY, -1, @nay), NULL), (1, 3, DATEADD(DAY, -80, @nay), @nay, 5);
PRINT N'-- Tra cứu Lan: phải ra đúng 2 gói (PT hết hạn hôm nay, Gym còn 7 ngày)';
EXEC dbo.b_TraCuuHoiVien @SDT = '0911111112';
GO
-- Quyền: tài khoản ứng dụng gọi thủ tục được, tự ghi bảng thì không.
CREATE USER t_App WITHOUT LOGIN; ALTER ROLE fitlife_b ADD MEMBER t_App;
GRANT EXECUTE ON dbo.t_Loi TO t_App;
EXECUTE AS USER = 't_App';
EXEC dbo.t_Loi N'Ứng dụng gọi thủ tục được', N'EXEC dbo.b_CapNhatHoiVien 3, N''Chị Cúc'', ''0933333334'', NULL', 0;
EXEC dbo.t_Loi N'Ứng dụng tự nâng hạng bị chặn', N'UPDATE dbo.HOI_VIEN SET TongChiTieu = 0 WHERE MaHV = 1', 229;
EXEC dbo.t_Loi N'Ứng dụng tự thêm gói bị chặn', N'INSERT dbo.GOI_HOI_VIEN (MaHV, MaHM, NgayKichHoat, NgayHetHan) VALUES (1, 1, ''20260101'', ''20260201'')', 229;
REVERT;
SELECT CASE WHEN ISNULL(Mong, '') = ISNULL(Ra, '') THEN 'DAT' ELSE 'SAI' END AS KetQua, Ten, Mong, Ra FROM dbo.KQ ORDER BY Id;
IF EXISTS (SELECT 1 FROM dbo.KQ WHERE ISNULL(Mong, '') <> ISNULL(Ra, '')) THROW 51491, N'Có ca kiểm thử sai', 1;
IF (SELECT COUNT(*) FROM dbo.KQ) <> 44 THROW 51492, N'Thiếu ca kiểm thử', 1;
SELECT COUNT(*) AS SoCaDat FROM dbo.KQ;
GO
