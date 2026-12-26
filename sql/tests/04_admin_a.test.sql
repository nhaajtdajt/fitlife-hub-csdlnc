-- Isolated NT35 functional tests. The NT24 provider below is a TEST FIXTURE ONLY.
-- Install 01, 02, 03, 08, 09 first; do not run this file on a project database.
SET NOCOUNT ON;
IF DB_NAME() NOT LIKE N'FitLife[_]A35[_]Test[_]%' OR @@TRANCOUNT<>0
 THROW 52900,N'An independent FitLife_A35_Test_* database is required.',1;
IF EXISTS(SELECT 1 FROM dbo.NHAN_VIEN) OR EXISTS(SELECT 1 FROM dbo.CHI_NHANH)
 THROW 52900,N'Tests require empty A tables; no existing data is removed.',1;
CREATE TABLE dbo.A35_TEST_RESULTS
 (Id INT IDENTITY PRIMARY KEY,Test NVARCHAR(150),Expected NVARCHAR(MAX),Actual NVARCHAR(MAX),Result VARCHAR(4));
GO
CREATE PROCEDURE dbo.a35_Assert @Test NVARCHAR(150),@Expected NVARCHAR(MAX),@Actual NVARCHAR(MAX)
AS
BEGIN
 INSERT dbo.A35_TEST_RESULTS(Test,Expected,Actual,Result)
 VALUES(@Test,@Expected,@Actual,CASE WHEN @Expected=@Actual THEN 'PASS' ELSE 'FAIL' END);
 IF @Expected<>@Actual OR @Actual IS NULL THROW 52999,N'NT35 assertion failed; inspect A35_TEST_RESULTS.',1;
END;
GO
DECLARE @Error INT=NULL,@Actual NVARCHAR(MAX);
BEGIN TRY EXEC dbo.a_ThemChiNhanh N'CN',N'DC','TEST','06:00','22:00',100; END TRY
BEGIN CATCH SET @Error=ERROR_NUMBER(); END CATCH;
SELECT @Actual=CONCAT(@Error,';',@@TRANCOUNT,';',(SELECT COUNT(*) FROM dbo.CHI_NHANH));
EXEC dbo.a35_Assert N'Missing NT24 fails closed',N'52000;0;0',@Actual;
CREATE TABLE dbo.A35_TEST_USERS(UserId INT PRIMARY KEY,UserRole NVARCHAR(20) NOT NULL,MaNV INT NULL);
CREATE TABLE dbo.A35_TEST_ASSIGNMENTS(UserId INT NOT NULL,MaCN INT NOT NULL,PRIMARY KEY(UserId,MaCN));
INSERT dbo.A35_TEST_USERS VALUES(1,N'Superadmin',NULL),(2,N'BranchAdmin',NULL),(3,N'BranchAdmin',NULL),(4,N'PT',101),(5,N'PT',102);
INSERT dbo.A35_TEST_ASSIGNMENTS VALUES(2,1),(2,2),(3,2);
GO
CREATE PROCEDURE dbo.nt24_AuthorizeA
 @Operation NVARCHAR(40),@MaCN INT=NULL,@MaNV INT=NULL,@Allowed BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 -- Mock contract, not production authentication. No role/branch list from context.
 SET @Allowed=0;
 DECLARE @UserId INT=TRY_CONVERT(INT,SESSION_CONTEXT(N'UserId')),
  @Role NVARCHAR(20),@Self INT,@D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
 SELECT @Role=UserRole,@Self=MaNV FROM dbo.A35_TEST_USERS WHERE UserId=@UserId;
 IF @Role=N'Superadmin' AND @Operation IN(N'Branch.Read',N'Branch.Create',N'Branch.Update') SET @Allowed=1;
 IF @Role=N'PT' AND @Self=@MaNV AND @Operation IN(N'Employee.Read',N'Employee.WorkHistory',N'Salary.Read') SET @Allowed=1;
 IF @Role=N'BranchAdmin'
 BEGIN
  IF @MaCN IS NOT NULL AND EXISTS(SELECT 1 FROM dbo.A35_TEST_ASSIGNMENTS WHERE UserId=@UserId AND MaCN=@MaCN)
    AND @Operation IN(N'Branch.Read',N'Branch.Update',N'Employee.Create',N'Commission.Read',N'Commission.Schedule',N'Commission.Cancel')
   SET @Allowed=1;
  IF @MaNV IS NOT NULL AND @Operation IN(N'Employee.Read',N'Employee.UpdateInfo',N'Employee.Retire',N'Employee.WorkHistory',N'Salary.Read',N'Salary.Initialize',N'Salary.Schedule',N'Salary.Cancel')
    AND EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC s JOIN dbo.A35_TEST_ASSIGNMENTS a ON a.MaCN=s.MaCN
     WHERE a.UserId=@UserId AND s.MaNV=@MaNV AND s.NgayBatDau<=@D AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@D))
   SET @Allowed=1;
  -- Conservative fixture: BranchAdmin may not read history in unassigned branches.
  IF @Operation=N'Employee.WorkHistory' AND EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC s
    WHERE s.MaNV=@MaNV AND NOT EXISTS(SELECT 1 FROM dbo.A35_TEST_ASSIGNMENTS a WHERE a.UserId=@UserId AND a.MaCN=s.MaCN))
   SET @Allowed=0;
 END;
END;
GO
SET IDENTITY_INSERT dbo.CHI_NHANH ON;
INSERT dbo.CHI_NHANH(MaCN,TenCN,DiaChi,SDT,GioMoCua,GioDongCua,SucChua)
 VALUES(1,N'CN1',N'DC1','TEST-CN1','06:00','22:00',100),(2,N'CN2',N'DC2','TEST-CN2','06:00','22:00',100);
SET IDENTITY_INSERT dbo.CHI_NHANH OFF;
SET IDENTITY_INSERT dbo.NHAN_VIEN ON;
INSERT dbo.NHAN_VIEN(MaNV,HoTen,SDT,ChucVu,MaCNHienTai,LuongCoBan)
 VALUES(101,N'PT1','TEST-101',N'PT',1,12000000),(102,N'PT2','TEST-102',N'PT',2,13000000),
 (103,N'LT','TEST-103',N'Lễ tân',1,8000000);
SET IDENTITY_INSERT dbo.NHAN_VIEN OFF;
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau,NgayKetThuc)
 SELECT MaNV,MaCNHienTai,DATEADD(day,-60,@D),NULL FROM dbo.NHAN_VIEN;
INSERT dbo.HOA_HONG_CHI_NHANH(MaCN,NgayBatDau,NgayKetThuc,MucHoaHongMoiBuoi)
 VALUES(1,DATEADD(day,-60,@D),NULL,100000),(2,DATEADD(day,-60,@D),NULL,120000);
CREATE TABLE dbo.LICH_HEN_PT
 (MaLH INT PRIMARY KEY,MaNV INT NOT NULL REFERENCES dbo.NHAN_VIEN(MaNV),
 MaCN INT NOT NULL REFERENCES dbo.CHI_NHANH(MaCN),NgayTap DATE NOT NULL,
 ThoiGianBatDau TIME(0) NOT NULL,TrangThai TINYINT NOT NULL CHECK(TrangThai IN(0,1,2)));
INSERT dbo.LICH_HEN_PT VALUES(501,101,1,DATEADD(day,1,@D),'18:00',0);
GO
CREATE PROCEDURE dbo.a35_ExpectError @Test NVARCHAR(150),@Sql NVARCHAR(MAX),@ExpectedError INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Before NVARCHAR(MAX),@After NVARCHAR(MAX),@Error INT=NULL,@Actual NVARCHAR(MAX),@Expected NVARCHAR(MAX);
 SELECT @Before=CONCAT(
  (SELECT * FROM dbo.CHI_NHANH ORDER BY MaCN FOR JSON PATH,INCLUDE_NULL_VALUES),
  (SELECT * FROM dbo.NHAN_VIEN ORDER BY MaNV FOR JSON PATH,INCLUDE_NULL_VALUES),
  (SELECT * FROM dbo.LICH_SU_CONG_TAC ORDER BY MaLSCT FOR JSON PATH,INCLUDE_NULL_VALUES),
  (SELECT * FROM dbo.HOA_HONG_CHI_NHANH ORDER BY MaHHCN FOR JSON PATH,INCLUDE_NULL_VALUES));
 BEGIN TRY EXEC sys.sp_executesql @Sql; END TRY BEGIN CATCH SET @Error=ERROR_NUMBER(); END CATCH;
 SELECT @After=CONCAT(
  (SELECT * FROM dbo.CHI_NHANH ORDER BY MaCN FOR JSON PATH,INCLUDE_NULL_VALUES),
  (SELECT * FROM dbo.NHAN_VIEN ORDER BY MaNV FOR JSON PATH,INCLUDE_NULL_VALUES),
  (SELECT * FROM dbo.LICH_SU_CONG_TAC ORDER BY MaLSCT FOR JSON PATH,INCLUDE_NULL_VALUES),
  (SELECT * FROM dbo.HOA_HONG_CHI_NHANH ORDER BY MaHHCN FOR JSON PATH,INCLUDE_NULL_VALUES));
 SELECT @Actual=CONCAT(@Error,';unchanged=',CASE WHEN @Before=@After THEN 1 ELSE 0 END,';tx=',@@TRANCOUNT),
  @Expected=CONCAT(@ExpectedError,';unchanged=1;tx=0');
 EXEC dbo.a35_Assert @Test,@Expected,@Actual;
END;
GO
EXEC sys.sp_set_session_context N'UserId',1;
EXEC dbo.a_ThemChiNhanh N'CN3',N'DC3','TEST-CN3','07:00','21:00',90;
DECLARE @Actual NVARCHAR(MAX);
SELECT @Actual=CONCAT(COUNT(*),';',MIN(SucChua)) FROM dbo.CHI_NHANH WHERE TenCN=N'CN3';
EXEC dbo.a35_Assert N'Create branch persists fields',N'1;90',@Actual;
EXEC dbo.a35_ExpectError N'Invalid branch hours rollback',N'EXEC dbo.a_ThemChiNhanh N''BAD'',N''DC'',''TEST'',''22:00'',''06:00'',100',52005;
EXEC dbo.a35_ExpectError N'Invalid branch capacity rollback',N'EXEC dbo.a_ThemChiNhanh N''BAD'',N''DC'',''TEST'',''06:00'',''22:00'',0',52005;
EXEC dbo.a35_ExpectError N'Oversize name rejected before truncation',N'DECLARE @Name NVARCHAR(MAX)=REPLICATE(N''X'',101);EXEC dbo.a_ThemChiNhanh @Name,N''DC'',''TEST'',''06:00'',''22:00'',100',52005;
EXEC dbo.a35_ExpectError N'Superadmin cannot read PT',N'EXEC dbo.a_TraCuuNhanVien 101',52001;
EXEC sys.sp_set_session_context N'UserId',2;
EXEC dbo.a_CapNhatChiNhanh 1,N'CN1 NEW',N'DC1','TEST-CN1','06:00','22:00',110;
SELECT @Actual=CONCAT(TenCN,';',SucChua) FROM dbo.CHI_NHANH WHERE MaCN=1;
EXEC dbo.a35_Assert N'Update branch fields and preserve id',N'CN1 NEW;110',@Actual;
EXEC dbo.a_CapNhatThongTinNhanVien 101,N'PT1 NEW','TEST-NEW';
SELECT @Actual=CONCAT(HoTen,';',SDT,';',ChucVu,';',LuongCoBan,';',MaCNHienTai,';',
 (SELECT COUNT(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=101)) FROM dbo.NHAN_VIEN WHERE MaNV=101;
EXEC dbo.a35_Assert N'Update only name and phone',N'PT1 NEW;TEST-NEW;PT;12000000;1;1',@Actual;
EXEC sys.sp_set_session_context N'UserId',3;
EXEC dbo.a35_ExpectError N'BranchAdmin cannot update unassigned branch',N'EXEC dbo.a_CapNhatChiNhanh 1,N''BAD'',N''DC'',''TEST'',''06:00'',''22:00'',100',52001;
EXEC dbo.a35_ExpectError N'BranchAdmin cannot read unassigned PT',N'EXEC dbo.a_TraCuuNhanVien 101',52001;
EXEC sys.sp_set_session_context N'UserId',4;
EXEC dbo.a35_ExpectError N'PT cannot read another PT',N'EXEC dbo.a_TraCuuNhanVien 102',52001;
EXEC dbo.a35_ExpectError N'PT cannot edit own name via admin operation',N'EXEC dbo.a_CapNhatThongTinNhanVien 101,N''BAD'',''TEST''',52001;
EXEC sys.sp_set_session_context N'UserId',2;
EXEC dbo.a35_ExpectError N'Retirement refuses future PT booking',N'EXEC dbo.a_NghiViecNhanVien 101',52014;
EXEC dbo.a35_ExpectError N'New hours cannot invalidate booking',N'EXEC dbo.a_CapNhatChiNhanh 1,N''CN1 NEW'',N''DC1'',''TEST-CN1'',''06:00'',''18:00'',110',52008;
EXEC dbo.a_NghiViecNhanVien 103;
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
SELECT @Actual=CONCAT(COUNT(*),';',CASE WHEN MAX(NgayKetThuc)=@D THEN 1 ELSE 0 END,';',
 (SELECT MaCNHienTai FROM dbo.NHAN_VIEN WHERE MaNV=103)) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=103;
EXEC dbo.a35_Assert N'Non-PT retirement closes D and keeps cache in D',N'1;1;1',@Actual;
EXEC dbo.a35_ExpectError N'Repeated retirement refused unchanged',N'EXEC dbo.a_NghiViecNhanVien 103',52013;
-- The assignment table, not a branch list in context, is consulted every time.
UPDATE dbo.A35_TEST_ASSIGNMENTS SET MaCN=3 WHERE UserId=3 AND MaCN=2;
EXEC sys.sp_set_session_context N'UserId',3;
EXEC dbo.a35_ExpectError N'Revoked branch assignment is effective immediately',N'EXEC dbo.a_TraCuuNhanVien 102',52001;
EXEC sys.sp_set_session_context N'UserId',4;
EXEC sys.sp_set_session_context N'UserRole',N'Superadmin';
EXEC dbo.a35_ExpectError N'Untrusted role context ignored by fixture adapter',N'EXEC dbo.a_ThemChiNhanh N''BAD'',N''DC'',''TEST'',''06:00'',''22:00'',100',52001;
CREATE USER a35_admin_user WITHOUT LOGIN;
ALTER ROLE a_admin_operator ADD MEMBER a35_admin_user;
CREATE USER a35_pt_user WITHOUT LOGIN;
ALTER ROLE a_pt_reader ADD MEMBER a35_pt_user;
EXECUTE AS USER='a35_pt_user';
DECLARE @Self TABLE(MaNV INT,HoTen NVARCHAR(100),SDT VARCHAR(20),ChucVu NVARCHAR(30),MaCNHienTai INT,LuongHieuLuc BIGINT,LuongLuuSan BIGINT,NgayNghiepVu DATE,DaDongBo BIT,TrangThaiLuong VARCHAR(8));
INSERT @Self EXEC dbo.a_TraCuuNhanVien 101;
DECLARE @SelfCount INT=(SELECT COUNT(*) FROM @Self),@Denied INT=NULL;
BEGIN TRY UPDATE dbo.NHAN_VIEN SET HoTen=N'BAD' WHERE MaNV=101; END TRY
BEGIN CATCH SET @Denied=ERROR_NUMBER(); END CATCH;
REVERT;
SELECT @Actual=CONCAT(@SelfCount,';',@Denied);
EXEC dbo.a35_Assert N'PT execute ownership chain and DML denial',N'1;229',@Actual;
EXEC sys.sp_set_session_context N'UserId',2;
EXECUTE AS USER='a35_admin_user';
EXEC dbo.a_CapNhatThongTinNhanVien 101,N'PT1 ROLE','TEST-ROLE';
SET @Denied=NULL;
BEGIN TRY UPDATE dbo.NHAN_VIEN SET LuongCoBan=1 WHERE MaNV=101; END TRY
BEGIN CATCH SET @Denied=ERROR_NUMBER(); END CATCH;
REVERT;
SELECT @Actual=CONCAT(HoTen,';',LuongCoBan,';',@Denied) FROM dbo.NHAN_VIEN WHERE MaNV=101;
EXEC dbo.a35_Assert N'Admin execute ownership chain and salary DML denial',N'PT1 ROLE;12000000;229',@Actual;
GO
SELECT Test,Expected,Actual,Result FROM dbo.A35_TEST_RESULTS ORDER BY Id;
