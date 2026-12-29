-- Dữ liệu cho KB-A1, C2: PT điều chuyển giữa tháng có buổi dạy ở cả hai chi nhánh, và lịch đã đặt cho hai ngày tới.
-- Chạy sau sql/tests/c/seed.sql. Mỗi gói dạy một khung cố định nên không trùng giờ của hội viên hay PT.
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @HomNay DATE = dbo.C_Now(), @Dau DATE, @Cuoi DATE;
SELECT @Dau = DATEADD(MONTH, -1, DATETRUNC(MONTH, @HomNay)), @Cuoi = EOMONTH(@HomNay, -1);
-- PT đổi chi nhánh bên trong tháng trước.
SELECT TOP (60) MaNV, ROW_NUMBER() OVER (ORDER BY MaNV) AS k INTO #a_pt
FROM (SELECT l.MaNV FROM dbo.LICH_SU_CONG_TAC AS l JOIN dbo.NHAN_VIEN AS n ON n.MaNV = l.MaNV AND n.ChucVu = N'PT'
      WHERE l.NgayBatDau > @Dau AND l.NgayBatDau <= @Cuoi) AS x ORDER BY MaNV;
SELECT ROW_NUMBER() OVER (ORDER BY g.MaHV) AS i, g.MaGHV INTO #a_goi
FROM (SELECT g.MaGHV, g.MaHV, ROW_NUMBER() OVER (PARTITION BY g.MaHV ORDER BY g.MaGHV) AS r
      FROM dbo.GOI_HOI_VIEN AS g JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = g.MaHM AND m.LoaiHangMuc = N'PT'
      WHERE g.NgayKichHoat <= @Dau AND g.NgayHetHan >= @Cuoi AND g.SoBuoiConLai >= 22
        AND NOT EXISTS (SELECT 1 FROM dbo.LICH_HEN_PT AS l JOIN dbo.GOI_HOI_VIEN AS k ON k.MaGHV = l.MaGHV WHERE k.MaHV = g.MaHV)) AS g
WHERE g.r = 1;
BEGIN TRANSACTION;
INSERT dbo.LICH_HEN_PT (MaGHV, MaNV, MaCN, NgayTap, ThoiGianBatDau, TrangThai)
SELECT g.MaGHV, p.MaNV, l.MaCN, n.Ngay, TIMEFROMPARTS(8 + s.value * 3, 0, 0, 0, 0), 2
FROM #a_pt AS p CROSS JOIN GENERATE_SERIES(0, 2) AS s
JOIN #a_goi AS g ON g.i = (p.k - 1) * 3 + s.value + 1
CROSS JOIN GENERATE_SERIES(0, 30) AS d
CROSS APPLY (SELECT DATEADD(DAY, d.value, @Dau) AS Ngay) AS n
JOIN dbo.LICH_SU_CONG_TAC AS l ON l.MaNV = p.MaNV AND l.NgayBatDau <= n.Ngay AND (l.NgayKetThuc IS NULL OR l.NgayKetThuc >= n.Ngay)
WHERE n.Ngay <= @Cuoi AND DATEDIFF(DAY, '19000101', n.Ngay) % 7 < 5                -- thứ hai đến thứ sáu, tối đa 23 ngày
  AND NOT EXISTS (SELECT 1 FROM dbo.LICH_HEN_PT AS x WHERE x.MaNV = p.MaNV AND x.NgayTap = n.Ngay AND x.ThoiGianBatDau = TIMEFROMPARTS(8 + s.value * 3, 0, 0, 0, 0) AND x.TrangThai <> 1)
  AND (SELECT COUNT(*) FROM GENERATE_SERIES(0, d.value) AS v WHERE DATEDIFF(DAY, '19000101', DATEADD(DAY, v.value, @Dau)) % 7 < 5) <= 22;
UPDATE g SET SoBuoiConLai -= x.n FROM dbo.GOI_HOI_VIEN AS g
JOIN (SELECT l.MaGHV, COUNT(*) AS n FROM dbo.LICH_HEN_PT AS l JOIN #a_goi AS k ON k.MaGHV = l.MaGHV GROUP BY l.MaGHV) AS x ON x.MaGHV = g.MaGHV;
COMMIT;
-- 120 lịch đã đặt cho ngày mai và ngày kia, theo cùng điều kiện với C_Dat (khung hợp lệ, gói còn hạn và còn buổi).
DECLARE @hv INT, @nv INT, @cn INT, @ngay DATE, @gio TIME(0);
DECLARE c CURSOR LOCAL STATIC FOR
    SELECT h.MaHV, k.MaNV, k.MaCN, k.Ngay, k.Gio
    FROM (SELECT n.MaNV, n.MaCNHienTai AS MaCN, DATEADD(DAY, 1 + n.MaNV % 2, @HomNay) AS Ngay, TIMEFROMPARTS(7 + n.MaNV % 12, 0, 0, 0, 0) AS Gio,
                 ROW_NUMBER() OVER (ORDER BY n.MaNV DESC) AS i
          FROM dbo.NHAN_VIEN AS n WHERE n.ChucVu = N'PT' AND n.MaCNHienTai IS NOT NULL) AS k
    JOIN (SELECT MaHV, ROW_NUMBER() OVER (ORDER BY MaHV DESC) AS i
          FROM (SELECT DISTINCT g.MaHV FROM dbo.GOI_HOI_VIEN AS g JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = g.MaHM AND m.LoaiHangMuc = N'PT'
                WHERE g.NgayKichHoat <= @HomNay AND g.NgayHetHan > DATEADD(DAY, 2, @HomNay) AND g.SoBuoiConLai > 0) AS x) AS h ON h.i = k.i
    WHERE k.i <= 120;
OPEN c; FETCH c INTO @hv, @nv, @cn, @ngay, @gio;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT dbo.LICH_HEN_PT (MaGHV, MaNV, MaCN, NgayTap, ThoiGianBatDau)
    SELECT TOP (1) g.MaGHV, @nv, @cn, @ngay, @gio FROM dbo.GOI_HOI_VIEN AS g JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = g.MaHM AND m.LoaiHangMuc = N'PT'
    WHERE g.MaHV = @hv AND g.NgayKichHoat <= @ngay AND g.NgayHetHan >= @ngay AND g.SoBuoiConLai > 0
      AND EXISTS (SELECT 1 FROM dbo.C_Khung(@cn, @ngay) AS q WHERE q.MaNV = @nv AND q.Gio = @gio)
    ORDER BY g.NgayHetHan, g.MaGHV;
    FETCH c INTO @hv, @nv, @cn, @ngay, @gio;
END;
SELECT TrangThai, COUNT(*) AS SoLich FROM dbo.LICH_HEN_PT GROUP BY TrangThai;
GO
