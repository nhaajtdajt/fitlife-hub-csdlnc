-- Lượt vào phòng tập 30 ngày gần nhất cho báo cáo lấp đầy: khoảng 9.000 lượt/ngày, 40% trong 17h-20h, mỗi lượt 45-135 phút.
-- Chạy sau sql/tests/c/seed.sql. Lượt hôm nay chỉ sinh tới giờ chạy, nên có người đang ở trong phòng. Chỉ dùng gói Gym/Yoga còn hạn đúng ngày đó (R14).
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME() NOT LIKE N'FitLife[_]Demo%' THROW 51990, N'Chỉ chạy trên database FitLife_Demo*', 1;
DECLARE @Nay DATETIME2(3) = dbo.C_Now(), @d INT = 29, @Ngay DATE, @so INT;
CREATE TABLE #a_g (i INT IDENTITY(0, 1) PRIMARY KEY, MaGHV INT NOT NULL);
BEGIN TRANSACTION;
-- Thay lượt vào của bộ thử C, vốn dồn mỗi chi nhánh vào đúng một giờ trong ngày. Không bảng nào tham chiếu CHECK_IN.
TRUNCATE TABLE dbo.CHECK_IN;
WHILE @d >= 0
BEGIN
    SET @Ngay = DATEADD(DAY, -@d, CONVERT(DATE, @Nay));
    TRUNCATE TABLE #a_g;
    INSERT #a_g (MaGHV) SELECT g.MaGHV FROM dbo.GOI_HOI_VIEN AS g JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = g.MaHM AND m.LoaiHangMuc IN (N'Gym', N'Yoga')
    WHERE @Ngay BETWEEN g.NgayKichHoat AND g.NgayHetHan ORDER BY g.MaGHV;
    SET @so = @@ROWCOUNT;
    INSERT dbo.CHECK_IN (MaGHV, MaCN, ThoiGianVao, ThoiGianRa, ThietBiVao, ThietBiRa)
    SELECT g.MaGHV, x.MaCN, x.Vao, IIF(r.Ra <= @Nay, r.Ra, NULL), CONCAT(N'Cổng ', 1 + x.r / 3 % 2), IIF(r.Ra <= @Nay, CONCAT(N'Cổng ', 1 + x.r / 5 % 2), NULL)
    FROM (SELECT h.r, c.MaCN, c.GioDongCua, h.value,
                 DATEADD(SECOND, IIF(h.r % 10 < 4, 61200 + h.r / 100 % 10800, 21600 + h.r / 100 % 39600), CONVERT(DATETIME2(3), @Ngay)) AS Vao
          FROM (SELECT value, ABS(CONVERT(BIGINT, CHECKSUM(HASHBYTES('MD5', CONCAT('vao', @Ngay, '|', value))))) AS r FROM GENERATE_SERIES(1, 9000)) AS h
          -- Chi nhánh đông hay vắng theo sức chứa.
          JOIN (SELECT MaCN, GioDongCua, SUM(SucChua) OVER (ORDER BY MaCN) - SucChua AS tu, SUM(SucChua) OVER (ORDER BY MaCN) AS den, SUM(SucChua) OVER () AS tong FROM dbo.CHI_NHANH) AS c
            ON h.r / 7 % c.tong >= c.tu AND h.r / 7 % c.tong < c.den) AS x
    JOIN #a_g AS g ON g.i = CONVERT(BIGINT, x.value) * 7919 % @so
    CROSS APPLY (SELECT IIF(DATEADD(MINUTE, 45 + x.r / 13 % 91, x.Vao) > DATEADD(HOUR, 22, CONVERT(DATETIME2(3), @Ngay)), DATEADD(HOUR, 22, CONVERT(DATETIME2(3), @Ngay)), DATEADD(MINUTE, 45 + x.r / 13 % 91, x.Vao)) AS Ra) AS r
    WHERE x.Vao <= @Nay;
    SET @d -= 1;
END;
COMMIT;
SELECT COUNT(*) AS SoLuot, SUM(IIF(ThoiGianRa IS NULL, 1, 0)) AS DangMo FROM dbo.CHECK_IN;
GO
