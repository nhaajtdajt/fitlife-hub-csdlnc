-- Sau 02. Hỗ trợ báo cáo tại T theo chi nhánh. Lọc cả phiên từ tháng trước.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.CHECK_IN') AND name='IX_C_CN_Ra')
    CREATE INDEX IX_C_CN_Ra ON dbo.CHECK_IN(MaCN,ThoiGianRa)
        INCLUDE(MaGHV,ThoiGianVao) ON ps_C_Thang(ThoiGianVao);
GO
