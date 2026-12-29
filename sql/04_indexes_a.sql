-- Optional candidate for #63. Run after 01_tables_a.sql; no changes to C indexes.
-- Existing UQ(MaNV,NgayBatDau) and UQ(MaCN,NgayBatDau) already support prefix seeks.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.NHAN_VIEN')
 AND name=N'IX_A_NHAN_VIEN_ChiNhanh')
 CREATE INDEX IX_A_NHAN_VIEN_ChiNhanh ON dbo.NHAN_VIEN(MaCNHienTai)
 INCLUDE(HoTen,SDT,ChucVu) WHERE MaCNHienTai IS NOT NULL;
GO
-- #63: đo trên lịch PT thật, báo cáo hoa hồng cả tháng giảm 793.400 còn 567.120 trang vì không phải quay lại bảng lấy MaCN, NgayKetThuc.
-- Bảng chỉ khoảng 1.000 dòng, ghi khoảng 10 lần/tháng nên chi phí thêm không đáng kể. Xem docs/gd2/a/do-hieu-nang.md.
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.LICH_SU_CONG_TAC')
 AND name=N'IX_A_LSCT_BaoPhu')
 CREATE INDEX IX_A_LSCT_BaoPhu ON dbo.LICH_SU_CONG_TAC(MaNV,NgayBatDau) INCLUDE(MaCN,NgayKetThuc);
GO
