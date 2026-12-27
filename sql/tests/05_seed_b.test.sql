-- Kiểm tra dữ liệu sau 06_seed_b.sql và 07_seed_hoa_don_b.sql. Mỗi dòng SoLoi phải bằng 0.
SET NOCOUNT ON;
DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS;     -- không ra dòng nào nghĩa là khóa ngoại và CHECK đều đúng
DECLARE @k TABLE (Ten NVARCHAR(200), SoLoi BIGINT);
INSERT @k SELECT N'Bảng minh họa dưới 70.000 dòng', COUNT(*) FROM (VALUES ((SELECT COUNT(*) FROM dbo.HOI_VIEN)),
    ((SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN)), ((SELECT COUNT(*) FROM dbo.HOA_DON)), ((SELECT COUNT(*) FROM dbo.CHI_TIET_HOA_DON))) AS b (n) WHERE n < 70000;
INSERT @k SELECT N'Khóa ngoại hoặc CHECK bị tắt/không tin cậy', (SELECT COUNT(*) FROM sys.foreign_keys WHERE is_not_trusted = 1 OR is_disabled = 1)
    + (SELECT COUNT(*) FROM sys.check_constraints WHERE is_not_trusted = 1 OR is_disabled = 1);
INSERT @k SELECT N'R12: gói sai loại, hạn hoặc số buổi', COUNT(*) FROM dbo.GOI_HOI_VIEN g JOIN dbo.HANG_MUC_CUNG_CAP m ON m.MaHM = g.MaHM
    WHERE m.LoaiHangMuc = N'Sản phẩm' OR g.NgayHetHan <> IIF(m.ThoiHanThang IS NULL, DATEADD(DAY, 6, g.NgayKichHoat), DATEADD(DAY, -1, DATEADD(MONTH, m.ThoiHanThang, g.NgayKichHoat)))
       OR IIF(m.SoBuoiBanDau IS NULL, 1, 0) <> IIF(g.SoBuoiConLai IS NULL, 1, 0) OR g.SoBuoiConLai > m.SoBuoiBanDau;
INSERT @k SELECT N'Mua gói trước ngày đăng ký', COUNT(*) FROM dbo.GOI_HOI_VIEN g JOIN dbo.HOI_VIEN v ON v.MaHV = g.MaHV WHERE g.NgayKichHoat < v.NgayDangKy;
INSERT @k SELECT N'R13: số gói khác số lượng trên hóa đơn', COUNT(*) FROM
    (SELECT MaHV, MaHM, NgayKichHoat AS Ngay, COUNT(*) AS n FROM dbo.GOI_HOI_VIEN GROUP BY MaHV, MaHM, NgayKichHoat) g
    FULL JOIN (SELECT h.MaHV, d.MaHM, CONVERT(DATE, h.NgayLap) AS Ngay, SUM(d.SoLuong) AS n FROM dbo.HOA_DON h JOIN dbo.CHI_TIET_HOA_DON d ON d.MaHD = h.MaHD
               JOIN dbo.HANG_MUC_CUNG_CAP m ON m.MaHM = d.MaHM WHERE m.LoaiHangMuc <> N'Sản phẩm' GROUP BY h.MaHV, d.MaHM, CONVERT(DATE, h.NgayLap)) d
    ON d.MaHV = g.MaHV AND d.MaHM = g.MaHM AND d.Ngay = g.Ngay WHERE ISNULL(g.n, 0) <> ISNULL(d.n, 0);
INSERT @k SELECT N'R11: chi tiêu hoặc điểm lệch hóa đơn', COUNT(*) FROM dbo.HOI_VIEN v
    LEFT JOIN (SELECT MaHV, SUM(IIF(YEAR(NgayLap) = YEAR(DATEADD(HOUR, 7, SYSUTCDATETIME())), TongTien, 0)) AS Nam, SUM(TongTien / 100000) AS Diem FROM dbo.HOA_DON GROUP BY MaHV) h ON h.MaHV = v.MaHV
    WHERE v.TongChiTieu <> ISNULL(h.Nam, 0) OR v.DiemTichLuy <> ISNULL(h.Diem, 0);
INSERT @k SELECT N'Tổng tiền hóa đơn lệch chi tiết', COUNT(*) FROM dbo.HOA_DON h
    LEFT JOIN (SELECT MaHD, SUM(SoLuong * DonGia) AS t FROM dbo.CHI_TIET_HOA_DON GROUP BY MaHD) d ON d.MaHD = h.MaHD WHERE d.t IS NULL OR h.TongTien <> d.t - h.GiamGia;
INSERT @k SELECT N'Người lập không thuộc chi nhánh ngày đó', COUNT(*) FROM dbo.HOA_DON h WHERE NOT EXISTS (SELECT 1 FROM dbo.LICH_SU_CONG_TAC l
    WHERE l.MaNV = h.MaNV AND l.MaCN = h.MaCN AND l.NgayBatDau <= CONVERT(DATE, h.NgayLap) AND (l.NgayKetThuc IS NULL OR l.NgayKetThuc >= CONVERT(DATE, h.NgayLap)));
SELECT SoLoi, Ten FROM @k;
SELECT RTRIM(Hang) AS Hang, COUNT(*) AS SoHoiVien FROM dbo.HOI_VIEN GROUP BY Hang;
IF EXISTS (SELECT 1 FROM @k WHERE SoLoi <> 0) THROW 51493, N'Dữ liệu mẫu có lỗi', 1;
GO
