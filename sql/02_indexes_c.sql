-- Biên tháng từ dữ liệu sớm nhất đến hết năm tiếp theo. Chạy lại để mở rộng.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @d date=(SELECT MIN(ThoiGianVao) FROM dbo.CHECK_IN),
        @today date=DATEADD(hour,7,SYSUTCDATETIME());
SET @d=DATETRUNC(month,ISNULL(@d,@today));
IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name='pf_C_Thang')
BEGIN
    CREATE PARTITION FUNCTION pf_C_Thang(datetime2(3)) AS RANGE RIGHT FOR VALUES ();
    CREATE PARTITION SCHEME ps_C_Thang AS PARTITION pf_C_Thang ALL TO ([PRIMARY]);
END;
WHILE @d<=DATEFROMPARTS(YEAR(@today)+2,1,1)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sys.partition_range_values v JOIN sys.partition_functions f
        ON v.function_id=f.function_id WHERE f.name='pf_C_Thang' AND v.value=CAST(@d AS datetime2(3)))
    BEGIN
        ALTER PARTITION SCHEME ps_C_Thang NEXT USED [PRIMARY];
        ALTER PARTITION FUNCTION pf_C_Thang() SPLIT RANGE (@d);
    END;
    SET @d=DATEADD(month,1,@d);
END;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.CHECK_IN')
    AND name='CX_C_Vao' AND data_space_id=(SELECT data_space_id FROM sys.partition_schemes WHERE name='ps_C_Thang'))
    CREATE UNIQUE CLUSTERED INDEX CX_C_Vao ON dbo.CHECK_IN(ThoiGianVao,MaCI)
        WITH (DROP_EXISTING=ON) ON ps_C_Thang(ThoiGianVao);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.CHECK_IN') AND name='IX_C_Mo')
    CREATE INDEX IX_C_Mo ON dbo.CHECK_IN(MaGHV,ThoiGianVao DESC,MaCI DESC)
        INCLUDE(ThoiGianRa) WHERE ThoiGianRa IS NULL ON [PRIMARY];
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.LICH_HEN_PT') AND name='IX_C_Goi')
    CREATE INDEX IX_C_Goi ON dbo.LICH_HEN_PT(MaGHV,NgayTap,ThoiGianBatDau) INCLUDE(TrangThai);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.LICH_HEN_PT') AND name='IX_C_DenGio')
    CREATE INDEX IX_C_DenGio ON dbo.LICH_HEN_PT(NgayTap,ThoiGianBatDau,MaLH) INCLUDE(MaGHV) WHERE TrangThai=0;
COMMIT;
GO
