-- Test-only extension. Run after 04 in SAME isolated test DB; not production NT24.
SET NOCOUNT ON;
IF DB_NAME() NOT LIKE N'FitLife[_]A35[_]Test[_]%' THROW 52900,N'Isolated NT35 DB required.',1;
INSERT dbo.A35_TEST_USERS VALUES(6,N'Service',NULL);
DECLARE @Provider NVARCHAR(MAX)=OBJECT_DEFINITION(OBJECT_ID(N'dbo.nt24_AuthorizeA'));
SET @Provider=REPLACE(@Provider,N'CREATE PROCEDURE',N'ALTER PROCEDURE');
-- Insert fixture service authorization immediately before the final END.
DECLARE @End INT=LEN(@Provider)-CHARINDEX(REVERSE(N'END;'),REVERSE(@Provider))+1;
SET @Provider=STUFF(@Provider,@End-3,4,N'IF @Role=N''Service'' AND @Operation IN(N''Salary.Migrate'',N''Salary.Sync'') SET @Allowed=1; END;');
EXEC sys.sp_executesql @Provider;
GO
CREATE PROCEDURE dbo.a35_HistorySnapshot @Value NVARCHAR(MAX) OUTPUT
AS
SELECT @Value=CONCAT(
 (SELECT * FROM dbo.CHI_NHANH ORDER BY MaCN FOR JSON PATH,INCLUDE_NULL_VALUES),
 (SELECT * FROM dbo.NHAN_VIEN ORDER BY MaNV FOR JSON PATH,INCLUDE_NULL_VALUES),
 (SELECT * FROM dbo.LICH_SU_CONG_TAC ORDER BY MaLSCT FOR JSON PATH,INCLUDE_NULL_VALUES),
 (SELECT * FROM dbo.LICH_SU_LUONG ORDER BY MaLSL FOR JSON PATH,INCLUDE_NULL_VALUES),
 (SELECT * FROM dbo.HOA_HONG_CHI_NHANH ORDER BY MaHHCN FOR JSON PATH,INCLUDE_NULL_VALUES),
 (SELECT * FROM dbo.A_LICH_SU_HUY ORDER BY MaHuy FOR JSON PATH,INCLUDE_NULL_VALUES),
 (SELECT * FROM dbo.A_LUONG_CHUYEN_DOI ORDER BY Ma FOR JSON PATH,INCLUDE_NULL_VALUES));
GO
CREATE PROCEDURE dbo.a35_HistoryError @Test NVARCHAR(150),@Sql NVARCHAR(MAX),@Error INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Before NVARCHAR(MAX),@After NVARCHAR(MAX),@Caught INT,@Actual NVARCHAR(MAX),@Expected NVARCHAR(MAX);
 EXEC dbo.a35_HistorySnapshot @Before OUTPUT;
 BEGIN TRY EXEC sys.sp_executesql @Sql; END TRY BEGIN CATCH SET @Caught=ERROR_NUMBER(); END CATCH;
 EXEC dbo.a35_HistorySnapshot @After OUTPUT;
 SELECT @Actual=CONCAT(@Caught,';unchanged=',CASE WHEN @Before=@After THEN 1 ELSE 0 END,';tx=',@@TRANCOUNT),
  @Expected=CONCAT(@Error,';unchanged=1;tx=0');
 EXEC dbo.a35_Assert @Test,@Expected,@Actual;
END;
GO
CREATE TRIGGER dbo.A35_TEST_MigrationFailure ON dbo.A_LUONG_CHUYEN_DOI AFTER INSERT
AS THROW 52912,N'Injected migration marker failure.',1;
GO
EXEC sys.sp_set_session_context N'UserId',6;
EXEC dbo.a35_HistoryError N'Migration downstream failure rolls back baseline rows',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52912;
DROP TRIGGER dbo.A35_TEST_MigrationFailure;
-- Invalid migration fixture only. No project data or old salaries are repaired.
ALTER TABLE dbo.NHAN_VIEN NOCHECK CONSTRAINT CK_NHAN_VIEN_LuongCoBan;
UPDATE dbo.NHAN_VIEN SET LuongCoBan=-1 WHERE MaNV=103;
EXEC dbo.a35_HistoryError N'Migration invalid salary rolls back all',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52103;
UPDATE dbo.NHAN_VIEN SET LuongCoBan=8000000 WHERE MaNV=103;
ALTER TABLE dbo.NHAN_VIEN WITH CHECK CHECK CONSTRAINT CK_NHAN_VIEN_LuongCoBan;
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),@Actual NVARCHAR(MAX);
EXEC dbo.a_KhoiTaoLichSuLuong @D;
SELECT @Actual=CONCAT(COUNT(*),';',SUM(CASE WHEN s.MucLuong=n.LuongCoBan AND s.NgayBatDau=@D AND s.NgayKetThuc IS NULL THEN 1 ELSE 0 END))
 FROM dbo.LICH_SU_LUONG s JOIN dbo.NHAN_VIEN n ON s.MaNV=n.MaNV;
EXEC dbo.a35_Assert N'Migration baseline uses existing values and conversion day',N'3;3',@Actual;
EXEC dbo.a_KhoiTaoLichSuLuong @D;
SELECT @Actual=CONCAT((SELECT COUNT(*) FROM dbo.LICH_SU_LUONG),';',(SELECT COUNT(*) FROM dbo.A_LUONG_CHUYEN_DOI));
EXEC dbo.a35_Assert N'Migration repeat is idempotent',N'3;1',@Actual;
EXEC dbo.a35_HistoryError N'Migration refuses a different date',N'DECLARE @D DATE=DATEADD(day,-1,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time''));EXEC dbo.a_KhoiTaoLichSuLuong @D',52102;
EXEC sys.sp_set_session_context N'UserId',2;
EXEC dbo.a_TiepNhanNhanVien N'New PT',N'TEST-NEW',N'PT',14000000,1;
SELECT @Actual=CONCAT(COUNT(*),';',SUM(CASE WHEN s.MucLuong=n.LuongCoBan THEN 1 ELSE 0 END),';',
 (SELECT COUNT(*) FROM dbo.LICH_SU_CONG_TAC w JOIN dbo.NHAN_VIEN n ON w.MaNV=n.MaNV WHERE n.HoTen=N'New PT'))
 FROM dbo.NHAN_VIEN n JOIN dbo.LICH_SU_LUONG s ON n.MaNV=s.MaNV WHERE n.HoTen=N'New PT';
EXEC dbo.a35_Assert N'Reception creates employee work and salary',N'1;1;1',@Actual;
EXEC dbo.a35_HistoryError N'Reception invalid salary leaves no data',N'EXEC dbo.a_TiepNhanNhanVien N''Bad'',N''TEST'',N''PT'',-1,1',52105;
DECLARE @Future DATE=DATEADD(day,5,@D),@NewSalary INT;
EXEC dbo.a_LenLichLuong 101,15000000,@Future;
SELECT @NewSalary=MaLSL FROM dbo.LICH_SU_LUONG WHERE MaNV=101 AND NgayBatDau=@Future;
SELECT @Actual=CONCAT((SELECT COUNT(*) FROM dbo.LICH_SU_LUONG WHERE MaNV=101),';',
 (SELECT COUNT(*) FROM dbo.LICH_SU_LUONG WHERE MaNV=101 AND NgayKetThuc=DATEADD(day,-1,@Future)),';',
 (SELECT LuongCoBan FROM dbo.NHAN_VIEN WHERE MaNV=101));
EXEC dbo.a35_Assert N'Schedule salary joins boundaries and preserves current salary',N'2;1;12000000',@Actual;
EXEC dbo.a35_HistoryError N'Second future salary refused',N'DECLARE @D DATE=DATEADD(day,6,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time''));EXEC dbo.a_LenLichLuong 101,16000000,@D',52109;
EXEC dbo.a35_HistoryError N'Salary start today refused',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_LenLichLuong 102,16000000,@D',52107;
EXEC dbo.a_HuyLichLuong 101,@NewSalary,N'Owner cancelled pending change';
SELECT @Actual=CONCAT((SELECT COUNT(*) FROM dbo.LICH_SU_LUONG WHERE MaNV=101 AND NgayKetThuc IS NULL),';',
 (SELECT COUNT(*) FROM dbo.A_LICH_SU_HUY WHERE Loai='Salary' AND MaLich=@NewSalary AND NguoiThucHien=N'2' AND MucTien=15000000));
EXEC dbo.a35_Assert N'Cancel salary archives and reopens predecessor',N'1;1',@Actual;
EXEC dbo.a35_HistoryError N'Effective salary cannot be cancelled',N'DECLARE @Id INT=(SELECT MaLSL FROM dbo.LICH_SU_LUONG WHERE MaNV=101);EXEC dbo.a_HuyLichLuong 101,@Id,N''Bad''',52114;
INSERT dbo.LICH_SU_LUONG(MaNV,MucLuong,NgayBatDau,NgayKetThuc) VALUES(101,1,DATEADD(day,-1,@D),@D);
EXEC dbo.a35_HistoryError N'Salary overlap rejected without repair',N'DECLARE @D DATE=DATEADD(day,5,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time''));EXEC dbo.a_LenLichLuong 101,15000000,@D',52108;
DELETE dbo.LICH_SU_LUONG WHERE MaNV=101 AND NgayBatDau=DATEADD(day,-1,@D);
-- Fixture simulates an effective change; never override product clock.
UPDATE dbo.LICH_SU_LUONG SET MucLuong=16000000 WHERE MaNV=102;
EXEC sys.sp_set_session_context N'UserId',6;
EXEC dbo.a_DongBoLuongHienTai;
SELECT @Actual=CONCAT(LuongCoBan,';',(SELECT MucLuong FROM dbo.LICH_SU_LUONG WHERE MaNV=102)) FROM dbo.NHAN_VIEN WHERE MaNV=102;
EXEC dbo.a35_Assert N'Salary sync follows effective history',N'16000000;16000000',@Actual;
EXEC dbo.a_DongBoLuongHienTai;
SELECT @Actual=CONVERT(NVARCHAR(20),COUNT(*)) FROM dbo.NHAN_VIEN n JOIN dbo.LICH_SU_LUONG s ON n.MaNV=s.MaNV
 WHERE s.NgayBatDau<=@D AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@D) AND n.LuongCoBan<>s.MucLuong;
EXEC dbo.a35_Assert N'Salary rerun keeps consistent values',N'0',@Actual;
EXEC sys.sp_set_session_context N'UserId',2;
EXEC dbo.a_LenLichMucHoaHong 1,150000,@Future;
DECLARE @NewRate INT=(SELECT MaHHCN FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=1 AND NgayBatDau=@Future);
SELECT @Actual=CONCAT(COUNT(*),';',MIN(MucHoaHongMoiBuoi),';',MAX(MucHoaHongMoiBuoi)) FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=1;
EXEC dbo.a35_Assert N'Commission schedule preserves effective rate',N'2;100000;150000',@Actual;
EXEC dbo.a35_HistoryError N'Commission duplicate or out of order refused',N'DECLARE @D DATE=DATEADD(day,5,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time''));EXEC dbo.a_LenLichMucHoaHong 1,160000,@D',52111;
EXEC dbo.a_HuyLichMucHoaHong 1,@NewRate,N'Owner cancelled rate';
SELECT @Actual=CONCAT((SELECT COUNT(*) FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=1 AND NgayKetThuc IS NULL),';',
 (SELECT COUNT(*) FROM dbo.A_LICH_SU_HUY WHERE Loai='Commission' AND MaLich=@NewRate AND MaCN=1 AND MucTien=150000 AND NgayBatDau=@Future AND NgayKetThuc IS NULL AND NguoiThucHien=N'2' AND LyDo=N'Owner cancelled rate' AND ThoiDiemUtc IS NOT NULL));
EXEC dbo.a35_Assert N'Commission audit contains full values and identity',N'1;1',@Actual;
EXEC dbo.a35_HistoryError N'Effective commission cannot be cancelled',N'DECLARE @Id INT=(SELECT MaHHCN FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=1);EXEC dbo.a_HuyLichMucHoaHong 1,@Id,N''Bad''',52114;
GO
-- Test-only fault after audit INSERT and history DELETE.
CREATE TRIGGER dbo.A35_TEST_FailPredecessor ON dbo.HOA_HONG_CHI_NHANH AFTER UPDATE
AS THROW 52910,N'Injected predecessor update failure.',1;
GO
DISABLE TRIGGER dbo.A35_TEST_FailPredecessor ON dbo.HOA_HONG_CHI_NHANH;
DECLARE @Future DATE=DATEADD(day,5,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'));
EXEC dbo.a_LenLichMucHoaHong 1,150000,@Future;
ENABLE TRIGGER dbo.A35_TEST_FailPredecessor ON dbo.HOA_HONG_CHI_NHANH;
EXEC dbo.a35_HistoryError N'Audit and cancel roll back after downstream failure',N'DECLARE @Id INT=(SELECT MaHHCN FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=1 AND NgayKetThuc IS NULL);EXEC dbo.a_HuyLichMucHoaHong 1,@Id,N''Rollback fixture''',52910;
DROP TRIGGER dbo.A35_TEST_FailPredecessor;
GO
CREATE TRIGGER dbo.A35_TEST_FailSalary ON dbo.LICH_SU_LUONG AFTER INSERT
AS THROW 52911,N'Injected salary INSERT failure.',1;
GO
EXEC dbo.a35_HistoryError N'Reception rolls back employee work and salary',N'EXEC dbo.a_TiepNhanNhanVien N''Rollback PT'',N''TEST'',N''PT'',14000000,1',52911;
DROP TRIGGER dbo.A35_TEST_FailSalary;
GO
CREATE USER a35_service_user WITHOUT LOGIN;
ALTER ROLE a_salary_service ADD MEMBER a35_service_user;
EXEC sys.sp_set_session_context N'UserId',6;
EXECUTE AS USER='a35_service_user';
EXEC dbo.a_DongBoLuongHienTai;
DECLARE @Denied INT;
BEGIN TRY UPDATE dbo.LICH_SU_LUONG SET MucLuong=1; END TRY BEGIN CATCH SET @Denied=ERROR_NUMBER(); END CATCH;
REVERT;
DECLARE @Actual NVARCHAR(MAX)=CONVERT(NVARCHAR(20),@Denied);
EXEC dbo.a35_Assert N'Service EXEC succeeds salary DML denied',N'229',@Actual;
EXEC sys.sp_set_session_context N'UserId',2;
EXECUTE AS USER='a35_admin_user';
EXEC dbo.a_TraCuuLichSuLuong 101;
SET @Denied=NULL;
BEGIN TRY DELETE dbo.A_LICH_SU_HUY; END TRY BEGIN CATCH SET @Denied=ERROR_NUMBER(); END CATCH;
REVERT;
SET @Actual=CONVERT(NVARCHAR(20),@Denied);
EXEC dbo.a35_Assert N'Admin history EXEC succeeds audit DELETE denied',N'229',@Actual;
GO

EXEC sys.sp_set_session_context N'UserId',6;
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
INSERT dbo.LICH_SU_LUONG(MaNV,MucLuong,NgayBatDau,NgayKetThuc) VALUES(101,1,DATEADD(day,-1,@D),@D);
EXEC dbo.a35_HistoryError N'Sync refuses salary overlap without partial cache writes',N'EXEC dbo.a_DongBoLuongHienTai',52106;
DELETE dbo.LICH_SU_LUONG WHERE MaNV=101 AND NgayBatDau=DATEADD(day,-1,@D);
-- Simulate a stale cache, then capture actual status and a no-op rerun.
UPDATE dbo.NHAN_VIEN SET LuongCoBan=1 WHERE MaNV=102;
EXEC sys.sp_set_session_context N'UserId',2;
EXEC dbo.a_TraCuuLuongHienTai 102;
-- Do not pass a date to product code; it always uses business time.
GO
