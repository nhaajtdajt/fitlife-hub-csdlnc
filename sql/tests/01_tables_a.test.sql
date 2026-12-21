-- Run from repository root: sqlcmd -S ".\SQLEXPRESS" -E -d tempdb -f 65001 -b -i sql/tests/01_tables_a.test.sql
-- All fixture tables and data are rolled back; existing matching table names cause an abort.
SET NOCOUNT ON;
USE tempdb;
IF EXISTS (SELECT 1 FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo') AND name IN ('CHI_NHANH','NHAN_VIEN','LICH_SU_CONG_TAC','HOA_HONG_CHI_NHANH'))
    THROW 51000, 'Validation requires unused table names in tempdb; no changes made.', 1;
BEGIN TRANSACTION;
GO
:r sql/01_tables_a.sql
GO
SET XACT_ABORT OFF;
DECLARE @Objects TABLE (id INT);
INSERT @Objects SELECT object_id FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo') AND name IN ('CHI_NHANH','NHAN_VIEN','LICH_SU_CONG_TAC','HOA_HONG_CHI_NHANH');
IF (SELECT COUNT(*) FROM @Objects) <> 4 THROW 51000, 'Table count mismatch', 1;
IF (SELECT COUNT(*) FROM sys.columns WHERE object_id IN (SELECT id FROM @Objects)) <> 23 THROW 51000, 'Column count mismatch', 1;
-- Exact column contract: names, order, SQL types, lengths, scale, NULL and IDENTITY.
DECLARE @ExpectedColumns TABLE
    (TableName SYSNAME, Ordinal INT, ColumnName SYSNAME, TypeName SYSNAME,
     ByteLength SMALLINT, ScaleValue TINYINT, Nullable BIT, IsIdentity BIT);
INSERT @ExpectedColumns VALUES
('CHI_NHANH',1,'MaCN','int',4,0,0,1),
('CHI_NHANH',2,'TenCN','nvarchar',200,0,0,0),
('CHI_NHANH',3,'DiaChi','nvarchar',510,0,0,0),
('CHI_NHANH',4,'SDT','varchar',20,0,0,0),
('CHI_NHANH',5,'GioMoCua','time',3,0,0,0),
('CHI_NHANH',6,'GioDongCua','time',3,0,0,0),
('CHI_NHANH',7,'SucChua','int',4,0,0,0),
('NHAN_VIEN',1,'MaNV','int',4,0,0,1),
('NHAN_VIEN',2,'HoTen','nvarchar',200,0,0,0),
('NHAN_VIEN',3,'SDT','varchar',20,0,0,0),
('NHAN_VIEN',4,'ChucVu','nvarchar',60,0,0,0),
('NHAN_VIEN',5,'MaCNHienTai','int',4,0,1,0),
('NHAN_VIEN',6,'LuongCoBan','bigint',8,0,0,0),
('LICH_SU_CONG_TAC',1,'MaLSCT','int',4,0,0,1),
('LICH_SU_CONG_TAC',2,'MaNV','int',4,0,0,0),
('LICH_SU_CONG_TAC',3,'MaCN','int',4,0,0,0),
('LICH_SU_CONG_TAC',4,'NgayBatDau','date',3,0,0,0),
('LICH_SU_CONG_TAC',5,'NgayKetThuc','date',3,0,1,0),
('HOA_HONG_CHI_NHANH',1,'MaHHCN','int',4,0,0,1),
('HOA_HONG_CHI_NHANH',2,'MaCN','int',4,0,0,0),
('HOA_HONG_CHI_NHANH',3,'NgayBatDau','date',3,0,0,0),
('HOA_HONG_CHI_NHANH',4,'NgayKetThuc','date',3,0,1,0),
('HOA_HONG_CHI_NHANH',5,'MucHoaHongMoiBuoi','bigint',8,0,0,0);
IF EXISTS
    (SELECT TableName,Ordinal,ColumnName,TypeName,ByteLength,ScaleValue,Nullable,IsIdentity FROM @ExpectedColumns
     EXCEPT
     SELECT OBJECT_NAME(object_id),column_id,name,TYPE_NAME(user_type_id),max_length,scale,is_nullable,is_identity
     FROM sys.columns WHERE object_id IN (SELECT id FROM @Objects))
    THROW 51000,'Exact column contract mismatch',1;
IF (SELECT COUNT(*) FROM sys.identity_columns WHERE object_id IN (SELECT id FROM @Objects)
    AND CONVERT(BIGINT,seed_value)=1 AND CONVERT(BIGINT,increment_value)=1) <> 4
    THROW 51000,'INT IDENTITY(1,1) contract mismatch',1;
IF (SELECT COUNT(*) FROM sys.key_constraints WHERE parent_object_id IN (SELECT id FROM @Objects) AND type='PK') <> 4 THROW 51000, 'PK mismatch', 1;
IF (SELECT COUNT(*) FROM sys.key_constraints WHERE parent_object_id IN (SELECT id FROM @Objects) AND type='UQ') <> 2 THROW 51000, 'UQ mismatch', 1;
IF (SELECT COUNT(*) FROM sys.check_constraints WHERE parent_object_id IN (SELECT id FROM @Objects) AND is_disabled=0 AND is_not_trusted=0) <> 7 THROW 51000, 'CHECK mismatch', 1;
IF (SELECT COUNT(*) FROM sys.foreign_keys WHERE parent_object_id IN (SELECT id FROM @Objects) AND delete_referential_action=0 AND update_referential_action=0 AND is_disabled=0 AND is_not_trusted=0) <> 4 THROW 51000, 'FK mismatch', 1;
IF EXISTS (SELECT 1 FROM sys.default_constraints WHERE parent_object_id IN (SELECT id FROM @Objects)) THROW 51000, 'Unexpected default', 1;
IF (SELECT COUNT(*) FROM sys.columns WHERE object_id IN (SELECT id FROM @Objects) AND is_nullable=1) <> 3 THROW 51000, 'NULL count mismatch', 1;
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id IN (SELECT id FROM @Objects) AND is_nullable=1 AND NOT ((object_id=OBJECT_ID('dbo.NHAN_VIEN') AND name='MaCNHienTai') OR (object_id IN (OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND name='NgayKetThuc'))) THROW 51000, 'NULL columns mismatch', 1;
IF (SELECT COUNT(*) FROM sys.columns WHERE (object_id=OBJECT_ID('dbo.NHAN_VIEN') AND name='LuongCoBan') OR (object_id=OBJECT_ID('dbo.HOA_HONG_CHI_NHANH') AND name='MucHoaHongMoiBuoi')) <> 2 THROW 51000,'Money columns missing',1;
IF EXISTS (SELECT 1 FROM sys.columns WHERE ((object_id=OBJECT_ID('dbo.NHAN_VIEN') AND name='LuongCoBan') OR (object_id=OBJECT_ID('dbo.HOA_HONG_CHI_NHANH') AND name='MucHoaHongMoiBuoi')) AND (TYPE_NAME(user_type_id)<>'bigint' OR max_length<>8 OR precision<>19 OR scale<>0 OR is_nullable<>0)) THROW 51000,'BIGINT money metadata mismatch',1;
SELECT CAST(SERVERPROPERTY('ProductVersion') AS VARCHAR(40)) AS ProductVersion, CAST(SERVERPROPERTY('Edition') AS VARCHAR(80)) AS Edition;
SELECT OBJECT_NAME(c.object_id) AS TableName,c.name AS ColumnName,TYPE_NAME(c.user_type_id) AS TypeName,c.max_length,c.precision,c.scale,c.is_nullable,c.is_identity FROM sys.columns c JOIN @Objects o ON c.object_id=o.id ORDER BY c.object_id,c.column_id;
INSERT dbo.CHI_NHANH(TenCN,DiaChi,SDT,GioMoCua,GioDongCua,SucChua) VALUES (N'Chi nhánh thử',N'Địa chỉ thử','0123456789','06:00','22:00',100),(N'Chi nhánh thử',N'Địa chỉ thử','0123456789','06:00','22:00',100);
INSERT dbo.NHAN_VIEN(HoTen,SDT,ChucVu,MaCNHienTai,LuongCoBan) VALUES (N'Nguyễn Văn A','0123456789',N'PT',1,0),(N'Nguyễn Văn A','0123456789',N'Lễ tân',NULL,0),(N'B','0123456789',N'Quản lý chi nhánh',1,1),(N'C','0123456789',N'Nhân viên bán hàng',1,1);
INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau,NgayKetThuc) VALUES (1,1,'20261101','20261115'),(1,2,'20261116',NULL),(3,1,'20261101','20261101');
INSERT dbo.HOA_HONG_CHI_NHANH(MaCN,NgayBatDau,NgayKetThuc,MucHoaHongMoiBuoi) VALUES (1,'20261101','20261115',0),(1,'20261116',NULL,100000),(2,'20261101','20261101',1);
-- NULL FK is accepted; changing an FK to another existing parent is accepted.
UPDATE dbo.NHAN_VIEN SET MaCNHienTai=2 WHERE MaNV=2;
UPDATE dbo.NHAN_VIEN SET MaCNHienTai=NULL WHERE MaNV=2;
DECLARE @Cases TABLE (CaseName NVARCHAR(100), ExpectedError INT, SqlText NVARCHAR(MAX));
INSERT @Cases VALUES
(N'NULL salary',515,N'UPDATE dbo.NHAN_VIEN SET LuongCoBan=NULL WHERE MaNV=1'),
(N'NULL commission',515,N'UPDATE dbo.HOA_HONG_CHI_NHANH SET MucHoaHongMoiBuoi=NULL WHERE MaHHCN=1'),
(N'Salary overflow',8115,N'UPDATE dbo.NHAN_VIEN SET LuongCoBan=9223372036854775808 WHERE MaNV=1'),
(N'Commission overflow',8115,N'UPDATE dbo.HOA_HONG_CHI_NHANH SET MucHoaHongMoiBuoi=9223372036854775808 WHERE MaHHCN=1'),
(N'Opening hours equal',547,N'UPDATE dbo.CHI_NHANH SET GioDongCua=GioMoCua WHERE MaCN=1'),
(N'Opening hours reversed',547,N'UPDATE dbo.CHI_NHANH SET GioMoCua=''23:00'' WHERE MaCN=1'),
(N'Capacity zero',547,N'UPDATE dbo.CHI_NHANH SET SucChua=0 WHERE MaCN=1'),
(N'Invalid role',547,N'UPDATE dbo.NHAN_VIEN SET ChucVu=N''Khác'' WHERE MaNV=1'),
(N'Negative salary',547,N'UPDATE dbo.NHAN_VIEN SET LuongCoBan=-1 WHERE MaNV=1'),
(N'Work dates reversed',547,N'UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc=''20261031'' WHERE MaLSCT=1'),
(N'Rate dates reversed',547,N'UPDATE dbo.HOA_HONG_CHI_NHANH SET NgayKetThuc=''20261031'' WHERE MaHHCN=1'),
(N'Negative rate',547,N'UPDATE dbo.HOA_HONG_CHI_NHANH SET MucHoaHongMoiBuoi=-1 WHERE MaHHCN=1'),
(N'NV unknown CN',547,N'UPDATE dbo.NHAN_VIEN SET MaCNHienTai=2147483647 WHERE MaNV=1'),
(N'LSCT unknown NV',547,N'UPDATE dbo.LICH_SU_CONG_TAC SET MaNV=2147483647 WHERE MaLSCT=1'),
(N'LSCT unknown CN',547,N'UPDATE dbo.LICH_SU_CONG_TAC SET MaCN=2147483647 WHERE MaLSCT=1'),
(N'HHCN unknown CN',547,N'UPDATE dbo.HOA_HONG_CHI_NHANH SET MaCN=2147483647 WHERE MaHHCN=1'),
(N'Duplicate work AK',2627,N'INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau) VALUES(1,2,''20261101'')'),
(N'Duplicate rate AK',2627,N'INSERT dbo.HOA_HONG_CHI_NHANH(MaCN,NgayBatDau,MucHoaHongMoiBuoi) VALUES(1,''20261101'',0)'),
(N'Required branch name',515,N'UPDATE dbo.CHI_NHANH SET TenCN=NULL WHERE MaCN=1'),
(N'Required role',515,N'UPDATE dbo.NHAN_VIEN SET ChucVu=NULL WHERE MaNV=1'),
(N'Required work NV',515,N'UPDATE dbo.LICH_SU_CONG_TAC SET MaNV=NULL WHERE MaLSCT=1'),
(N'Required rate start',515,N'UPDATE dbo.HOA_HONG_CHI_NHANH SET NgayBatDau=NULL WHERE MaHHCN=1'),
(N'Delete referenced branch',547,N'DELETE dbo.CHI_NHANH WHERE MaCN=1'),
(N'Delete employee with history',547,N'DELETE dbo.NHAN_VIEN WHERE MaNV=1'),
(N'Update identity PK',8102,N'UPDATE dbo.CHI_NHANH SET MaCN=100 WHERE MaCN=1');
DECLARE @Case NVARCHAR(100),@Expected INT,@Sql NVARCHAR(MAX),@Passed INT=0;
DECLARE Checks CURSOR LOCAL FAST_FORWARD FOR SELECT CaseName,ExpectedError,SqlText FROM @Cases;
OPEN Checks;
FETCH NEXT FROM Checks INTO @Case,@Expected,@Sql;
WHILE @@FETCH_STATUS=0
BEGIN
    BEGIN TRY
        EXEC sys.sp_executesql @Sql;
        THROW 51000,'Expected rejection did not occur',1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> @Expected
        BEGIN
            PRINT @Case;
            THROW;
        END;
        SET @Passed+=1;
    END CATCH;
    FETCH NEXT FROM Checks INTO @Case,@Expected,@Sql;
END;
CLOSE Checks;
DEALLOCATE Checks;
-- Values above INT and DECIMAL(18,0) limits, and the BIGINT upper bound.
UPDATE dbo.NHAN_VIEN SET LuongCoBan=2147483648 WHERE MaNV=1;
UPDATE dbo.HOA_HONG_CHI_NHANH SET MucHoaHongMoiBuoi=2147483648 WHERE MaHHCN=1;
UPDATE dbo.NHAN_VIEN SET LuongCoBan=1000000000000000000 WHERE MaNV=1;
UPDATE dbo.HOA_HONG_CHI_NHANH SET MucHoaHongMoiBuoi=1000000000000000000 WHERE MaHHCN=1;
UPDATE dbo.NHAN_VIEN SET LuongCoBan=9223372036854775807 WHERE MaNV=1;
UPDATE dbo.HOA_HONG_CHI_NHANH SET MucHoaHongMoiBuoi=9223372036854775807 WHERE MaHHCN=1;
IF (SELECT LuongCoBan FROM dbo.NHAN_VIEN WHERE MaNV=1)<>CONVERT(BIGINT,'9223372036854775807') THROW 51000,'Salary bound mismatch',1;
IF (SELECT MucHoaHongMoiBuoi FROM dbo.HOA_HONG_CHI_NHANH WHERE MaHHCN=1)<>CONVERT(BIGINT,'9223372036854775807') THROW 51000,'Commission bound mismatch',1;
-- Owner D02: overlap protection belongs to business transactions in Issue #55.
-- Show the documented limitation: different starts may still overlap.
INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau,NgayKetThuc) VALUES(1,1,'20261110','20261120');
INSERT dbo.HOA_HONG_CHI_NHANH(MaCN,NgayBatDau,NgayKetThuc,MucHoaHongMoiBuoi) VALUES(1,'20261110','20261120',1);
IF XACT_STATE()<>1 OR @@TRANCOUNT<>1 THROW 51000,'Unexpected transaction state',1;
ROLLBACK TRANSACTION;
IF EXISTS (SELECT 1 FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name IN ('CHI_NHANH','NHAN_VIEN','LICH_SU_CONG_TAC','HOA_HONG_CHI_NHANH')) THROW 51000,'Rollback cleanup failed',1;
SELECT @Passed AS ExpectedRejectionsPassed, 'PASS: DDL, metadata, valid cases, documented overlap limitation, rollback cleanup' AS Result;
