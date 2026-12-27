-- SQL Server 2022. Phải giữ cùng SET options trên mọi kết nối ghi A/B/C/D.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO
-- Vật lý hóa điều kiện loại gói và số lượt. Không lưu "còn hạn hôm nay".
IF OBJECT_ID('dbo.C_QuyenCong','V') IS NULL
EXEC(N'CREATE VIEW dbo.C_QuyenCong WITH SCHEMABINDING AS
SELECT g.MaGHV,g.NgayKichHoat,g.NgayHetHan,
    CASE WHEN (m.LoaiHangMuc IN (N''Gym'',N''Yoga'') AND
                    (g.SoBuoiConLai IS NULL OR g.SoBuoiConLai>0))
           OR (m.LoaiHangMuc IN (N''Spa'',N''Vé lượt'') AND g.SoBuoiConLai>0)
         THEN 1 ELSE 0 END AS DuDieuKien
FROM dbo.GOI_HOI_VIEN g JOIN dbo.HANG_MUC_CUNG_CAP m ON g.MaHM=m.MaHM');
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.C_QuyenCong') AND name='CX_C_QuyenCong')
    CREATE UNIQUE CLUSTERED INDEX CX_C_QuyenCong ON dbo.C_QuyenCong(MaGHV);
GO
CREATE OR ALTER PROCEDURE dbo.C_TraCongNhanh @DanhSach nvarchar(max) AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(ISJSON(@DanhSach,ARRAY),0)<>1 THROW 51005,N'Cần mảng JSON mã gói',1;
    DECLARE @ngay date=dbo.C_Now();
    SELECT ISNULL(STRING_AGG(CONVERT(varchar(1),IIF(q.DuDieuKien=1
         AND @ngay BETWEEN q.NgayKichHoat AND q.NgayHetHan,'1','0')),'')
         WITHIN GROUP (ORDER BY CONVERT(int,j.[key])),'') AS Quyen
    FROM OPENJSON(@DanhSach) j
    LEFT JOIN dbo.C_QuyenCong q WITH(NOEXPAND) ON q.MaGHV=CASE WHEN j.type=2 THEN TRY_CONVERT(int,j.value) END;
END;
GO
GRANT EXECUTE ON dbo.C_TraCongNhanh TO C_Operator;
GO
