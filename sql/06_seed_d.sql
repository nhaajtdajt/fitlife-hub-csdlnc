-- Task #62: danh mục 150 sản phẩm và tồn kho 12 chi nhánh. Chạy sau 06_seed_b.sql, TRƯỚC 07_seed_hoa_don_b.sql
-- (script 07 sinh HOA_DON, CHI_TIET_HOA_DON từ gói của B và các sản phẩm này).
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF EXISTS (SELECT 1 FROM dbo.TON_KHO) OR EXISTS (SELECT 1 FROM dbo.HANG_MUC_CUNG_CAP WHERE LoaiHangMuc = N'Sản phẩm')
    THROW 51092, N'Đã có sản phẩm hoặc tồn kho, không ghi đè', 1;
BEGIN TRANSACTION;
INSERT dbo.HANG_MUC_CUNG_CAP (TenSanPham, LoaiHangMuc, Gia)
SELECT CONCAT(n.Ten, N' ', CHOOSE(m.value, N'loại A', N'loại B', N'loại C', N'loại D', N'loại E', N'loại F', N'loại G', N'loại H', N'loại I', N'loại K')),
       N'Sản phẩm', n.Gia * (9 + m.value) / 10
FROM (VALUES (1, N'Whey 1kg', 900000), (2, N'Whey 2kg', 1600000), (3, N'Mass gainer', 850000), (4, N'BCAA', 600000), (5, N'Creatine', 450000),
             (6, N'Thanh protein', 40000), (7, N'Nước điện giải', 20000), (8, N'Bình nước', 80000), (9, N'Thảm yoga', 300000), (10, N'Găng tay tập', 150000),
             (11, N'Đai lưng', 350000), (12, N'Dây kháng lực', 120000), (13, N'Khăn tập', 60000), (14, N'Áo tập', 250000), (15, N'Túi thể thao', 400000)) AS n (k, Ten, Gia)
CROSS JOIN GENERATE_SERIES(1, 10) AS m ORDER BY n.k, m.value;
-- Tồn hiện tại sau các hóa đơn mẫu; cứ 25 dòng có 1 dòng hết hàng.
INSERT dbo.TON_KHO (MaCN, MaHM, SoLuongTon)
SELECT c.MaCN, h.MaHM, IIF((c.MaCN * 7 + h.MaHM) % 25 = 0, 0, 20 + (c.MaCN * 37 + h.MaHM * 53) % 180)
FROM dbo.CHI_NHANH AS c CROSS JOIN dbo.HANG_MUC_CUNG_CAP AS h WHERE h.LoaiHangMuc = N'Sản phẩm';
COMMIT;
SELECT COUNT(*) AS DongTonKho FROM dbo.TON_KHO;
GO
