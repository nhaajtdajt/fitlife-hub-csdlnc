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
