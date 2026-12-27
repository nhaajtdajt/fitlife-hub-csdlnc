-- Task #60, #64: hóa đơn khớp với gói của B, dùng để đo vấn đề 4 và làm dữ liệu nối B với D.
-- Cần 06_seed_a.sql, 06_seed_b.sql và 01_tables_d.sql của module D; HOA_DON đang trống.
-- 1.400 hóa đơn/ngày x 365 = 511.000: 650 chỉ có gói, 40 có cả gói và sản phẩm, 710 chỉ có sản phẩm.
-- Cuối script tính TongChiTieu, DiemTichLuy, Hang từ hóa đơn (R10, R11) nên không có số nào bịa riêng.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ARITHABORT ON;
DECLARE @Seed INT = ISNULL(TRY_CONVERT(INT, SESSION_CONTEXT(N'B.Seed')), 20261225),
        @Dau DATE = (SELECT MIN(NgayKichHoat) FROM dbo.GOI_HOI_VIEN);
IF @Dau IS NULL THROW 51482, N'Chạy 06_seed_b.sql trước', 1;
IF EXISTS (SELECT 1 FROM dbo.HOA_DON) THROW 51483, N'HOA_DON đã có dữ liệu, không ghi đè', 1;

BEGIN TRANSACTION;
IF NOT EXISTS (SELECT 1 FROM dbo.HANG_MUC_CUNG_CAP WHERE LoaiHangMuc = N'Sản phẩm')
    INSERT dbo.HANG_MUC_CUNG_CAP (TenSanPham, LoaiHangMuc, Gia) VALUES
    (N'Whey 1kg', N'Sản phẩm', 950000), (N'Bình nước', N'Sản phẩm', 85000), (N'Thảm yoga', N'Sản phẩm', 320000),
    (N'Găng tay tập', N'Sản phẩm', 150000), (N'Thanh protein', N'Sản phẩm', 45000);
SELECT ROW_NUMBER() OVER (ORDER BY MaHM) - 1 AS k, MaHM, Gia INTO #SP FROM dbo.HANG_MUC_CUNG_CAP WHERE LoaiHangMuc = N'Sản phẩm';
DECLARE @soSP INT = (SELECT COUNT(*) FROM #SP);

-- Mỗi ngày: 690 gói theo thứ tự MaGHV, rồi 710 đơn chỉ có sản phẩm.
SELECT ROW_NUMBER() OVER (ORDER BY Ngay, i) AS MaHD, Ngay, i, MaHV, MaHMGoi,
       ABS(CONVERT(BIGINT, CHECKSUM(HASHBYTES('MD5', CONCAT(@Seed, '|hd|', Ngay, '|', i))))) AS r
INTO #HD
FROM (SELECT NgayKichHoat AS Ngay, ROW_NUMBER() OVER (PARTITION BY NgayKichHoat ORDER BY MaGHV) AS i, MaHV, MaHM AS MaHMGoi
      FROM dbo.GOI_HOI_VIEN
      UNION ALL
      SELECT DATEADD(DAY, d.value, @Dau), i.value,
             50001 + ABS(CONVERT(BIGINT, CHECKSUM(HASHBYTES('MD5', CONCAT(@Seed, '|sp|', d.value, '|', i.value))))) % (51750 + 50 * (d.value + 1)), NULL
      FROM GENERATE_SERIES(0, 364) AS d CROSS JOIN GENERATE_SERIES(691, 1400) AS i) AS x;
CREATE UNIQUE CLUSTERED INDEX CX ON #HD (MaHD);

SELECT h.MaHD, h.MaHMGoi AS MaHM, 1 AS SoLuong, m.Gia AS DonGia INTO #CT
FROM #HD AS h JOIN dbo.HANG_MUC_CUNG_CAP AS m ON m.MaHM = h.MaHMGoi
UNION ALL
SELECT h.MaHD, s.MaHM, CONVERT(INT, 1 + h.r / 31 % 2), s.Gia
FROM #HD AS h JOIN #SP AS s ON s.k = h.r / 7 % @soSP WHERE h.i <= 40 OR h.i > 690;

-- Người lập: nhân viên không phải PT, đang công tác tại chi nhánh vào đúng ngày đó.
SELECT n.Ngay, l.MaCN, l.MaNV, ROW_NUMBER() OVER (PARTITION BY n.Ngay, l.MaCN ORDER BY l.MaNV) - 1 AS k,
       COUNT(*) OVER (PARTITION BY n.Ngay, l.MaCN) AS so
INTO #NV
FROM (SELECT DISTINCT Ngay FROM #HD) AS n
JOIN dbo.LICH_SU_CONG_TAC AS l ON l.NgayBatDau <= n.Ngay AND (l.NgayKetThuc IS NULL OR l.NgayKetThuc >= n.Ngay)
JOIN dbo.NHAN_VIEN AS v ON v.MaNV = l.MaNV AND v.ChucVu IN (N'Lễ tân', N'Nhân viên bán hàng');
CREATE UNIQUE CLUSTERED INDEX CX ON #NV (Ngay, MaCN, k);
IF EXISTS (SELECT 1 FROM (SELECT DISTINCT Ngay FROM #HD) AS n CROSS JOIN dbo.CHI_NHANH AS c
           WHERE NOT EXISTS (SELECT 1 FROM #NV AS v WHERE v.Ngay = n.Ngay AND v.MaCN = c.MaCN))
    THROW 51484, N'Có ngày chi nhánh không có nhân viên lập hóa đơn: kiểm tra ngày tham chiếu của dữ liệu A và B', 1;

SET IDENTITY_INSERT dbo.HOA_DON ON;
INSERT dbo.HOA_DON (MaHD, MaHV, MaNV, MaCN, NgayLap, GiamGia, TongTien, HinhThucThanhToan, DauVanTay)
SELECT h.MaHD, h.MaHV, n.MaNV, v.MaCN,
       DATEADD(SECOND, 21600 + h.r / 11 % 57600, CONVERT(DATETIME2(3), h.Ngay)),           -- 6h đến 22h
       g.GiamGia, t.Tong - g.GiamGia, CHOOSE(1 + h.r / 5 % 3, N'Tiền mặt', N'VNPay', N'Thẻ'), 0x00
FROM #HD AS h
JOIN dbo.HOI_VIEN AS v ON v.MaHV = h.MaHV
JOIN (SELECT MaHD, SUM(SoLuong * DonGia) AS Tong FROM #CT GROUP BY MaHD) AS t ON t.MaHD = h.MaHD
CROSS APPLY (SELECT IIF(h.r % 10 = 0, t.Tong / 10, 0) AS GiamGia) AS g                      -- 1/10 hóa đơn giảm 10%
JOIN #NV AS n ON n.Ngay = h.Ngay AND n.MaCN = v.MaCN AND n.k = h.r / 3 % n.so;
SET IDENTITY_INSERT dbo.HOA_DON OFF;
IF (SELECT COUNT(*) FROM dbo.HOA_DON) <> (SELECT COUNT(*) FROM #HD) THROW 51485, N'Thiếu hóa đơn', 1;
INSERT dbo.CHI_TIET_HOA_DON (MaHD, MaHM, SoLuong, DonGia) SELECT MaHD, MaHM, SoLuong, DonGia FROM #CT ORDER BY MaHD, MaHM;

UPDATE v SET TongChiTieu = t.Nam, DiemTichLuy = t.Diem,
       Hang = CASE WHEN t.Nam >= 50000000 THEN 'Platinum' WHEN t.Nam >= 20000000 THEN 'Gold' ELSE 'Silver' END
FROM dbo.HOI_VIEN AS v
JOIN (SELECT MaHV, SUM(IIF(YEAR(NgayLap) = YEAR(DATEADD(HOUR, 7, SYSUTCDATETIME())), TongTien, 0)) AS Nam, SUM(TongTien / 100000) AS Diem
      FROM dbo.HOA_DON GROUP BY MaHV) AS t ON t.MaHV = v.MaHV;
COMMIT;
SELECT (SELECT COUNT(*) FROM dbo.HOA_DON) AS HoaDon, (SELECT COUNT(*) FROM dbo.CHI_TIET_HOA_DON) AS ChiTiet;
GO
