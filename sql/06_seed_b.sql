-- Task #60: dữ liệu mẫu module B. Cần 01_tables_a.sql, 06_seed_a.sql, 01_tables_b.sql; ba bảng của B đang trống.
-- 120.000 hội viên, 30 gói trong danh mục, 251.850 gói đã mua trong 365 ngày trước ngày tham chiếu.
-- Cùng ngày tham chiếu và cùng seed thì ra cùng dữ liệu. Tùy chọn đặt trước khi chạy:
--   EXEC sys.sp_set_session_context N'B.ReferenceDate', '2026-12-25';   (mặc định: hôm nay)
--   EXEC sys.sp_set_session_context N'B.Seed', 20261225;
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @Ref DATE = ISNULL(TRY_CONVERT(DATE, SESSION_CONTEXT(N'B.ReferenceDate')), DATEADD(HOUR, 7, SYSUTCDATETIME())),
        @Seed INT = ISNULL(TRY_CONVERT(INT, SESSION_CONTEXT(N'B.Seed')), 20261225);
IF (SELECT COUNT(*) FROM dbo.CHI_NHANH WHERE MaCN BETWEEN 1 AND 12) <> 12
    THROW 51480, N'Chạy dữ liệu mẫu module A trước (cần 12 chi nhánh)', 1;
IF EXISTS (SELECT 1 FROM dbo.HOI_VIEN) OR EXISTS (SELECT 1 FROM dbo.HANG_MUC_CUNG_CAP) OR EXISTS (SELECT 1 FROM dbo.GOI_HOI_VIEN)
    THROW 51481, N'Bảng của B đã có dữ liệu, không ghi đè', 1;

BEGIN TRANSACTION;
SET IDENTITY_INSERT dbo.HANG_MUC_CUNG_CAP ON;
INSERT dbo.HANG_MUC_CUNG_CAP (MaHM, TenSanPham, LoaiHangMuc, Gia, ThoiHanThang, SoBuoiBanDau, DangKinhDoanh) VALUES
( 1, N'Gym 1 tháng',            N'Gym',  600000, 1, NULL, 1), ( 2, N'Gym 3 tháng',            N'Gym', 1650000, 3, NULL, 1),
( 3, N'Gym 6 tháng',            N'Gym', 3000000, 6, NULL, 1), ( 4, N'Gym 12 tháng',           N'Gym', 5400000, 12, NULL, 1),
( 5, N'Yoga 1 tháng',           N'Yoga', 700000, 1, NULL, 1), ( 6, N'Yoga 3 tháng',           N'Yoga', 1950000, 3, NULL, 1),
( 7, N'Yoga 6 tháng',           N'Yoga', 3600000, 6, NULL, 1), ( 8, N'Yoga 12 tháng',          N'Yoga', 6600000, 12, NULL, 1),
( 9, N'PT 3 tháng 12 buổi',     N'PT', 4800000, 3, 12, 1),    (10, N'PT 3 tháng 24 buổi',     N'PT', 9000000, 3, 24, 1),
(11, N'PT 6 tháng 48 buổi',     N'PT', 16800000, 6, 48, 1),   (12, N'PT 12 tháng 96 buổi',    N'PT', 31200000, 12, 96, 1),
(13, N'Vé Spa',                 N'Spa', 300000, NULL, 1, 1),  (14, N'Vé Spa thảo dược',       N'Spa', 450000, NULL, 1, 1),
(15, N'Vé xông hơi',            N'Spa', 200000, NULL, 1, 1),  (16, N'Vé lượt Gym',            N'Vé lượt', 100000, NULL, 1, 1),
(17, N'Vé lượt Yoga',           N'Vé lượt', 120000, NULL, 1, 1), (18, N'Vé lượt cuối tuần',    N'Vé lượt', 150000, NULL, 1, 1),
(19, N'Gym sinh viên 1 tháng',  N'Gym', 450000, 1, NULL, 1),  (20, N'Gym sinh viên 3 tháng',  N'Gym', 1200000, 3, NULL, 1),
(21, N'Gym sinh viên 6 tháng',  N'Gym', 2250000, 6, NULL, 1), (22, N'Gym sinh viên 12 tháng', N'Gym', 4200000, 12, NULL, 1),
(23, N'Yoga sinh viên 1 tháng', N'Yoga', 550000, 1, NULL, 1), (24, N'Yoga sinh viên 3 tháng', N'Yoga', 1500000, 3, NULL, 1),
(25, N'Yoga sinh viên 6 tháng', N'Yoga', 2850000, 6, NULL, 1),(26, N'Yoga sinh viên 12 tháng',N'Yoga', 5100000, 12, NULL, 1),
(27, N'PT giảm cân 3 tháng',    N'PT', 12000000, 3, 30, 1),   (28, N'PT giảm cân 6 tháng',    N'PT', 21000000, 6, 60, 1),
(29, N'Gym 6 tháng (gói cũ)',   N'Gym', 2700000, 6, NULL, 0), (30, N'PT 6 tháng (gói cũ)',    N'PT', 15000000, 6, 40, 0);
SET IDENTITY_INSERT dbo.HANG_MUC_CUNG_CAP OFF;

-- Hội viên 1..101.750 đăng ký từ trước; mỗi ngày trong năm qua thêm 50 người, nên mã càng lớn đăng ký càng muộn.
SELECT value AS n, ABS(CONVERT(BIGINT, CHECKSUM(HASHBYTES('MD5', CONCAT(@Seed, '|hv|', value))))) AS r
INTO #HV FROM GENERATE_SERIES(1, 120000);
SET IDENTITY_INSERT dbo.HOI_VIEN ON;
INSERT dbo.HOI_VIEN (MaHV, HoTen, SDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy, MaCN)
SELECT n,
       CONCAT(CHOOSE(1 + r % 10, N'Nguyễn', N'Trần', N'Lê', N'Phạm', N'Hoàng', N'Huỳnh', N'Phan', N'Vũ', N'Đặng', N'Bùi'), N' ',
              CHOOSE(1 + r / 10 % 8, N'Văn', N'Thị', N'Minh', N'Ngọc', N'Thanh', N'Hữu', N'Khánh', N'Gia'), N' ',
              CHOOSE(1 + r / 80 % 12, N'An', N'Bình', N'Châu', N'Dũng', N'Hà', N'Hùng', N'Lan', N'Linh', N'Nam', N'Phúc', N'Trang', N'Yến')),
       CONCAT('09', RIGHT(CONCAT('0000000', CONVERT(BIGINT, n) * 7919 % 100000000), 8)),   -- 7919 nguyên tố cùng nhau với 10^8 nên không trùng
       IIF(r % 5 = 0, NULL, CONCAT('hv', n, '@example.com')),
       CONCAT('0', RIGHT(CONCAT('00000000000', 79000000000 + CONVERT(BIGINT, n) * 104729 % 1000000000), 11)),
       CHOOSE(1 + r / 1000 % 20 / 9, N'Nam', N'Nữ', N'Khác'),
       DATEADD(DAY, -CONVERT(INT, r / 7 % 16000) - 6600, DATEADD(YEAR, -6, @Ref)),
       IIF(n <= 101750, DATEADD(DAY, -366 - (101750 - n) / 60, @Ref), DATEADD(DAY, -365 + (n - 101751) / 50, @Ref)),
       1 + r / 13 % 12
FROM #HV;
SET IDENTITY_INSERT dbo.HOI_VIEN OFF;

-- Mỗi ngày 690 gói: 300 Gym/Yoga 3-6-12 tháng, 60 gói 1 tháng, 30 vé lượt, 100 PT, 200 Spa (giả định G11 và bảng chung).
-- Người mua đang hoạt động là các mã trên 50.000 (khoảng 70.000 người); PT chỉ thuộc về khoảng 9.000 người trong số đó.
SELECT d.value AS Ngay, i.value AS i,
       ABS(CONVERT(BIGINT, CHECKSUM(HASHBYTES('MD5', CONCAT(@Seed, '|goi|', d.value, '|', i.value))))) AS r
INTO #GOI FROM GENERATE_SERIES(0, 364) AS d CROSS JOIN GENERATE_SERIES(1, 690) AS i;
INSERT dbo.GOI_HOI_VIEN (MaHV, MaHM, NgayKichHoat, NgayHetHan, SoBuoiConLai)
SELECT x.MaHV, x.MaHM, x.Ngay,
       CASE WHEN m.ThoiHanThang IS NULL THEN DATEADD(DAY, 6, x.Ngay) ELSE DATEADD(DAY, -1, DATEADD(MONTH, m.ThoiHanThang, x.Ngay)) END,
       m.SoBuoiBanDau
FROM (SELECT Ngay AS d, i, DATEADD(DAY, Ngay - 365, @Ref) AS Ngay,
             IIF(i BETWEEN 391 AND 490, 50008 + r % 9000 * 5, 50001 + r % (51750 + 50 * (Ngay + 1))) AS MaHV,
             CASE WHEN i <= 300 THEN CHOOSE(1 + r / 17 % 12, 2, 3, 4, 6, 7, 8, 20, 21, 22, 24, 25, 26)
                  WHEN i <= 360 THEN CHOOSE(1 + r / 17 % 4, 1, 5, 19, 23)
                  WHEN i <= 390 THEN 16 + r / 17 % 3
                  WHEN i <= 490 THEN CHOOSE(1 + r / 17 % 6, 9, 9, 10, 10, 27, 11)
                  ELSE 13 + r / 17 % 3 END AS MaHM
      FROM #GOI) AS x
JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = x.MaHM
ORDER BY x.d, x.i;
COMMIT;
SELECT (SELECT COUNT(*) FROM dbo.HOI_VIEN) AS HoiVien, (SELECT COUNT(*) FROM dbo.HANG_MUC_CUNG_CAP) AS HangMuc, (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN) AS Goi;
GO
