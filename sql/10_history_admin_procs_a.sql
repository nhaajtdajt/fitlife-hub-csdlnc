-- NT35 history extension; install 07, 08 first. NT24 is an external dependency.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.a_KhoiTaoLichSuLuong @NgayChuyenDoi DATE
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52100,N'Use an independent transaction.',1;
 IF (2 & @@OPTIONS)=2 THROW 52004,N'Batch discovery requires IMPLICIT_TRANSACTIONS OFF.',1;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 EXEC dbo.a_AdminRequireAccess N'Salary.Migrate';
 SELECT MaNV INTO #A35EmployeeSet FROM dbo.NHAN_VIEN;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @rc INT;
  EXEC @rc=sys.sp_getapplock @Resource=N'FitLife:A:SalaryMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=5000,@DbPrincipal='public';
  IF @rc<0 THROW 52101,N'Salary migration lock unavailable.',1;
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
  IF @NgayChuyenDoi IS NULL OR @NgayChuyenDoi>@D THROW 52102,N'Invalid conversion date.',1;
  IF EXISTS(SELECT 1 FROM dbo.A_LUONG_CHUYEN_DOI WHERE NgayChuyenDoi<>@NgayChuyenDoi)
   THROW 52102,N'Conversion date differs from the recorded migration.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.A_LUONG_CHUYEN_DOI) AND @NgayChuyenDoi<>@D
   THROW 52102,N'First migration must use today; do not infer past salaries.',1;
  DECLARE @Id INT;
  DECLARE EmployeeLocks CURSOR LOCAL STATIC READ_ONLY FOR SELECT MaNV FROM #A35EmployeeSet ORDER BY MaNV;
  OPEN EmployeeLocks; FETCH NEXT FROM EmployeeLocks INTO @Id;
  WHILE @@FETCH_STATUS=0
  BEGIN
   EXEC dbo.a_AdminLockEmployee @Id;
   FETCH NEXT FROM EmployeeLocks INTO @Id;
  END;
  CLOSE EmployeeLocks; DEALLOCATE EmployeeLocks;
  IF EXISTS(SELECT MaNV FROM dbo.NHAN_VIEN EXCEPT SELECT MaNV FROM #A35EmployeeSet)
   OR EXISTS(SELECT MaNV FROM #A35EmployeeSet EXCEPT SELECT MaNV FROM dbo.NHAN_VIEN)
   THROW 52003,N'Employee set changed; retry the entire batch.',1;
  EXEC dbo.a_AdminRequireAccess N'Salary.Migrate';
  IF EXISTS(SELECT 1 FROM dbo.NHAN_VIEN WHERE LuongCoBan IS NULL OR LuongCoBan<0)
   THROW 52103,N'Invalid salary; entire migration rolled back.',1;
  -- A recorded migration is verification-only; newly received staff must use reception.
  IF EXISTS(SELECT 1 FROM dbo.A_LUONG_CHUYEN_DOI)
  BEGIN
   IF EXISTS(SELECT 1 FROM dbo.NHAN_VIEN n WHERE NOT EXISTS(SELECT 1 FROM dbo.LICH_SU_LUONG s WHERE s.MaNV=n.MaNV))
    THROW 52103,N'Employee lacks salary history after conversion.',1;
  END
  ELSE
  BEGIN
   IF EXISTS(SELECT 1 FROM dbo.LICH_SU_LUONG) THROW 52103,N'Unexpected salary history before migration.',1;
   INSERT dbo.LICH_SU_LUONG(MaNV,MucLuong,NgayBatDau,NgayKetThuc)
    SELECT MaNV,LuongCoBan,@NgayChuyenDoi,NULL FROM dbo.NHAN_VIEN;
   INSERT dbo.A_LUONG_CHUYEN_DOI VALUES(1,@NgayChuyenDoi);
  END;
  IF EXISTS(SELECT 1 FROM dbo.LICH_SU_LUONG WHERE MucLuong IS NULL OR MucLuong<0
    OR NgayBatDau IS NULL OR (NgayKetThuc IS NOT NULL AND NgayKetThuc<NgayBatDau))
   THROW 52103,N'Invalid managed salary data; verification failed.',1;
  IF EXISTS(SELECT 1 FROM dbo.NHAN_VIEN n OUTER APPLY
    (SELECT COUNT_BIG(*) AS Cnt FROM dbo.LICH_SU_LUONG s WHERE s.MaNV=n.MaNV
     AND s.NgayBatDau<=@D AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@D))g WHERE g.Cnt<>1)
   THROW 52103,N'Missing or overlapping current salary; verification failed.',1;
  IF EXISTS(SELECT 1 FROM dbo.NHAN_VIEN n OUTER APPLY
    (SELECT MIN(NgayBatDau) AS HireDate FROM dbo.LICH_SU_CONG_TAC w WHERE w.MaNV=n.MaNV)w
    OUTER APPLY(SELECT MIN(NgayBatDau) AS FirstSalary FROM dbo.LICH_SU_LUONG l WHERE l.MaNV=n.MaNV)l
    WHERE w.HireDate IS NULL OR l.FirstSalary IS NULL
     OR l.FirstSalary<>CASE WHEN w.HireDate>@NgayChuyenDoi THEN w.HireDate ELSE @NgayChuyenDoi END)
   THROW 52103,N'Salary baseline date differs from conversion/reception date.',1;
  ;WITH Chain AS
   (SELECT MaNV,NgayBatDau,ROW_NUMBER() OVER(PARTITION BY MaNV ORDER BY NgayBatDau) AS Rn,
     LAG(NgayKetThuc) OVER(PARTITION BY MaNV ORDER BY NgayBatDau) AS PreviousEnd
    FROM dbo.LICH_SU_LUONG)
  SELECT MaNV INTO #BadSalaryChain FROM Chain
   WHERE Rn>1 AND (PreviousEnd IS NULL OR DATEDIFF(day,PreviousEnd,NgayBatDau)<>1);
  IF EXISTS(SELECT 1 FROM #BadSalaryChain)
   THROW 52103,N'Gap or overlap in managed salary chain; verification failed.',1;
  COMMIT;
  SELECT @NgayChuyenDoi AS NgayChuyenDoi;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_TiepNhanNhanVien
 @HoTen NVARCHAR(MAX),@SDT VARCHAR(MAX),@ChucVu NVARCHAR(30),@LuongCoBan BIGINT,@MaCN INT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52100,N'Use an independent transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminRequireAccess N'Employee.Create',@MaCN=@MaCN;
  IF NOT EXISTS(SELECT 1 FROM dbo.A_LUONG_CHUYEN_DOI) THROW 52104,N'Run salary conversion before reception.',1;
  IF @HoTen IS NULL OR LEN(LTRIM(RTRIM(@HoTen)))=0 OR DATALENGTH(@HoTen)>200
   OR @SDT IS NULL OR LEN(LTRIM(RTRIM(@SDT)))=0 OR DATALENGTH(@SDT)>20
   OR @LuongCoBan IS NULL OR @LuongCoBan<0 OR @ChucVu IS NULL
   OR @ChucVu NOT IN(N'PT',N'Lễ tân',N'Nhân viên bán hàng',N'Quản lý chi nhánh')
   THROW 52105,N'Invalid reception fields.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.CHI_NHANH WHERE MaCN=@MaCN) THROW 52006,N'Unknown branch.',1;
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),@MaNV INT;
  INSERT dbo.NHAN_VIEN(HoTen,SDT,ChucVu,MaCNHienTai,LuongCoBan) VALUES(@HoTen,@SDT,@ChucVu,@MaCN,@LuongCoBan);
  SET @MaNV=CONVERT(INT,SCOPE_IDENTITY());
  -- New identity is not visible to another writer until commit.
  EXEC dbo.a_AdminLockEmployee @MaNV;
  INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau,NgayKetThuc) VALUES(@MaNV,@MaCN,@D,NULL);
  INSERT dbo.LICH_SU_LUONG(MaNV,MucLuong,NgayBatDau,NgayKetThuc) VALUES(@MaNV,@LuongCoBan,@D,NULL);
  COMMIT;
  SELECT @MaNV AS MaNV,@D AS NgayBatDau;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_DongBoLuongHienTai
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52100,N'Use an independent transaction.',1;
 IF (2 & @@OPTIONS)=2 THROW 52004,N'Batch discovery requires IMPLICIT_TRANSACTIONS OFF.',1;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 EXEC dbo.a_AdminRequireAccess N'Salary.Sync';
 SELECT MaNV INTO #A35EmployeeSet FROM dbo.NHAN_VIEN;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @Id INT;
  DECLARE EmployeeLocks CURSOR LOCAL STATIC READ_ONLY FOR SELECT MaNV FROM #A35EmployeeSet ORDER BY MaNV;
  OPEN EmployeeLocks; FETCH NEXT FROM EmployeeLocks INTO @Id;
  WHILE @@FETCH_STATUS=0
  BEGIN
   EXEC dbo.a_AdminLockEmployee @Id;
   FETCH NEXT FROM EmployeeLocks INTO @Id;
  END;
  CLOSE EmployeeLocks; DEALLOCATE EmployeeLocks;
  IF EXISTS(SELECT MaNV FROM dbo.NHAN_VIEN EXCEPT SELECT MaNV FROM #A35EmployeeSet)
   OR EXISTS(SELECT MaNV FROM #A35EmployeeSet EXCEPT SELECT MaNV FROM dbo.NHAN_VIEN)
   THROW 52003,N'Employee set changed; retry the entire batch.',1;
  EXEC dbo.a_AdminRequireAccess N'Salary.Sync';
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),@Changed INT;
  SELECT n.MaNV,g.Cnt,g.MucLuong INTO #Salary FROM dbo.NHAN_VIEN n
   OUTER APPLY(SELECT COUNT_BIG(*) AS Cnt,MIN(s.MucLuong) AS MucLuong FROM dbo.LICH_SU_LUONG s
    WHERE s.MaNV=n.MaNV AND s.NgayBatDau<=@D AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@D))g;
  IF EXISTS(SELECT 1 FROM #Salary WHERE Cnt<>1) THROW 52106,N'Missing/overlapping effective salary; nothing synchronized.',1;
  UPDATE n SET LuongCoBan=s.MucLuong FROM dbo.NHAN_VIEN n JOIN #Salary s ON n.MaNV=s.MaNV WHERE n.LuongCoBan<>s.MucLuong;
  SET @Changed=@@ROWCOUNT;
  COMMIT;
  SELECT @D AS NgayDongBo,@Changed AS SoDongThayDoi;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_TraCuuLichSuLuong @MaNV INT
AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.a_AdminRequireAccess N'Salary.Read',@MaNV=@MaNV;
 SELECT MaLSL,MaNV,MucLuong,NgayBatDau,NgayKetThuc FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV ORDER BY NgayBatDau,MaLSL;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_LenLichLuong @MaNV INT,@MucLuong BIGINT,@NgayBatDau DATE
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52100,N'Use an independent transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminLockEmployee @MaNV;
  EXEC dbo.a_AdminRequireAccess N'Salary.Schedule',@MaNV=@MaNV;
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),@Prev INT,@Start DATE;
  IF @MucLuong IS NULL OR @MucLuong<0 OR @NgayBatDau IS NULL OR @NgayBatDau<=@D
   THROW 52107,N'Amount must be nonnegative; start must be in the future.',1;
  IF EXISTS(SELECT 1 FROM dbo.LICH_SU_LUONG a JOIN dbo.LICH_SU_LUONG b ON a.MaNV=b.MaNV AND a.MaLSL<b.MaLSL
   AND (a.NgayKetThuc IS NULL OR b.NgayBatDau<=a.NgayKetThuc)
   AND (b.NgayKetThuc IS NULL OR a.NgayBatDau<=b.NgayKetThuc) WHERE a.MaNV=@MaNV)
   THROW 52108,N'Overlapping history; no repair is performed.',1;
  IF EXISTS(SELECT 1 FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND NgayBatDau>@D)
   THROW 52109,N'One future salary change is already pending.',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV AND NgayBatDau<=@D AND (NgayKetThuc IS NULL OR NgayKetThuc>=@D))<>1
   THROW 52110,N'Employee is not uniquely active today.',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV AND NgayBatDau<=@NgayBatDau
    AND (NgayKetThuc IS NULL OR NgayKetThuc>=@NgayBatDau))<>1
   THROW 52118,N'Salary date is on or after planned retirement, or employment is ambiguous.',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND NgayBatDau<=@D AND (NgayKetThuc IS NULL OR NgayKetThuc>=@D))<>1
   THROW 52106,N'Expected exactly one effective history interval.',1;
  SELECT @Prev=MaLSL,@Start=NgayBatDau FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND NgayKetThuc IS NULL;
  IF @Prev IS NULL OR @Start>=@NgayBatDau THROW 52111,N'New interval must follow the open tail.',1;
  UPDATE dbo.LICH_SU_LUONG SET NgayKetThuc=DATEADD(day,-1,@NgayBatDau) WHERE MaLSL=@Prev;
  INSERT dbo.LICH_SU_LUONG(MaNV,MucLuong,NgayBatDau,NgayKetThuc) VALUES(@MaNV,@MucLuong,@NgayBatDau,NULL);
  DECLARE @New INT=CONVERT(INT,SCOPE_IDENTITY());
  COMMIT;
  SELECT @New AS MaLSL,@NgayBatDau AS NgayBatDau;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_HuyLichLuong @MaNV INT,@MaLSL INT,@LyDo NVARCHAR(MAX)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52100,N'Use an independent transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminLockEmployee @MaNV;
  EXEC dbo.a_AdminRequireAccess N'Salary.Cancel',@MaNV=@MaNV;
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),
   @Start DATE,@End DATE,@Money BIGINT,@Prev INT,@Actor NVARCHAR(128);
  IF SESSION_CONTEXT(N'UserId') IS NULL OR DATALENGTH(TRY_CONVERT(NVARCHAR(MAX),SESSION_CONTEXT(N'UserId')))>256
   THROW 52112,N'NT24 trusted audit identity is missing or too long.',1;
  SET @Actor=TRY_CONVERT(NVARCHAR(128),SESSION_CONTEXT(N'UserId'));
  IF @Actor IS NULL OR LEN(@Actor)=0 THROW 52112,N'NT24 trusted audit identity is missing.',1;
  IF @LyDo IS NULL OR LEN(LTRIM(RTRIM(@LyDo)))=0 OR DATALENGTH(@LyDo)>1000 THROW 52113,N'A cancellation reason of 1..500 characters is required.',1;
  SELECT @Start=NgayBatDau,@End=NgayKetThuc,@Money=MucLuong FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND MaLSL=@MaLSL;
  IF @Start IS NULL OR @Start<=@D THROW 52114,N'Only a not-yet-effective interval can be cancelled.',1;
  SELECT @Prev=MaLSL FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND NgayKetThuc=DATEADD(day,-1,@Start);
  IF @Prev IS NULL THROW 52115,N'Missing predecessor; cancellation refused.',1;
  IF EXISTS(SELECT 1 FROM dbo.LICH_SU_LUONG a JOIN dbo.LICH_SU_LUONG b ON a.MaNV=b.MaNV AND a.MaLSL<b.MaLSL
   AND (a.NgayKetThuc IS NULL OR b.NgayBatDau<=a.NgayKetThuc)
   AND (b.NgayKetThuc IS NULL OR a.NgayBatDau<=b.NgayKetThuc) WHERE a.MaNV=@MaNV)
   THROW 52108,N'Overlapping history; cancellation refused.',1;
  INSERT dbo.A_LICH_SU_HUY(Loai,MaLich,MaNV,MaCN,MucTien,NgayBatDau,NgayKetThuc,NguoiThucHien,ThoiDiemUtc,LyDo)
   VALUES('Salary',@MaLSL,@MaNV,NULL,@Money,@Start,@End,@Actor,SYSUTCDATETIME(),@LyDo);
  DELETE dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND MaLSL=@MaLSL AND NgayBatDau>@D;
  IF @@ROWCOUNT<>1 THROW 52116,N'History changed; cancellation rolled back.',1;
  UPDATE dbo.LICH_SU_LUONG SET NgayKetThuc=@End WHERE MaLSL=@Prev;
  COMMIT;
  SELECT @MaLSL AS MaLichDaHuy;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_TraCuuLichSuMucHoaHong @MaCN INT
AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.a_AdminRequireAccess N'Commission.Read',@MaCN=@MaCN;
 SELECT MaHHCN,MaCN,MucHoaHongMoiBuoi,NgayBatDau,NgayKetThuc FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=@MaCN ORDER BY NgayBatDau,MaHHCN;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_LenLichMucHoaHong @MaCN INT,@MucHoaHongMoiBuoi BIGINT,@NgayBatDau DATE
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52100,N'Use an independent transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminLockBranch @MaCN;
  EXEC dbo.a_AdminRequireAccess N'Commission.Schedule',@MaCN=@MaCN;
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),@Prev INT,@Start DATE;
  IF @MucHoaHongMoiBuoi IS NULL OR @MucHoaHongMoiBuoi<0 OR @NgayBatDau IS NULL OR @NgayBatDau<=@D
   THROW 52107,N'Amount must be nonnegative; start must be in the future.',1;
  IF EXISTS(SELECT 1 FROM dbo.HOA_HONG_CHI_NHANH a JOIN dbo.HOA_HONG_CHI_NHANH b ON a.MaCN=b.MaCN AND a.MaHHCN<b.MaHHCN
   AND (a.NgayKetThuc IS NULL OR b.NgayBatDau<=a.NgayKetThuc)
   AND (b.NgayKetThuc IS NULL OR a.NgayBatDau<=b.NgayKetThuc) WHERE a.MaCN=@MaCN)
   THROW 52108,N'Overlapping history; no repair is performed.',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=@MaCN AND NgayBatDau<=@D AND (NgayKetThuc IS NULL OR NgayKetThuc>=@D))<>1
   THROW 52106,N'Expected exactly one effective history interval.',1;
  SELECT @Prev=MaHHCN,@Start=NgayBatDau FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=@MaCN AND NgayKetThuc IS NULL;
  IF @Prev IS NULL OR @Start>=@NgayBatDau THROW 52111,N'New interval must follow the open tail.',1;
  UPDATE dbo.HOA_HONG_CHI_NHANH SET NgayKetThuc=DATEADD(day,-1,@NgayBatDau) WHERE MaHHCN=@Prev;
  INSERT dbo.HOA_HONG_CHI_NHANH(MaCN,MucHoaHongMoiBuoi,NgayBatDau,NgayKetThuc) VALUES(@MaCN,@MucHoaHongMoiBuoi,@NgayBatDau,NULL);
  DECLARE @New INT=CONVERT(INT,SCOPE_IDENTITY());
  COMMIT;
  SELECT @New AS MaHHCN,@NgayBatDau AS NgayBatDau;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_HuyLichMucHoaHong @MaCN INT,@MaHHCN INT,@LyDo NVARCHAR(MAX)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52100,N'Use an independent transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminLockBranch @MaCN;
  EXEC dbo.a_AdminRequireAccess N'Commission.Cancel',@MaCN=@MaCN;
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),
   @Start DATE,@End DATE,@Money BIGINT,@Prev INT,@Actor NVARCHAR(128);
  IF SESSION_CONTEXT(N'UserId') IS NULL OR DATALENGTH(TRY_CONVERT(NVARCHAR(MAX),SESSION_CONTEXT(N'UserId')))>256
   THROW 52112,N'NT24 trusted audit identity is missing or too long.',1;
  SET @Actor=TRY_CONVERT(NVARCHAR(128),SESSION_CONTEXT(N'UserId'));
  IF @Actor IS NULL OR LEN(@Actor)=0 THROW 52112,N'NT24 trusted audit identity is missing.',1;
  IF @LyDo IS NULL OR LEN(LTRIM(RTRIM(@LyDo)))=0 OR DATALENGTH(@LyDo)>1000 THROW 52113,N'A cancellation reason of 1..500 characters is required.',1;
  SELECT @Start=NgayBatDau,@End=NgayKetThuc,@Money=MucHoaHongMoiBuoi FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=@MaCN AND MaHHCN=@MaHHCN;
  IF @Start IS NULL OR @Start<=@D THROW 52114,N'Only a not-yet-effective interval can be cancelled.',1;
  SELECT @Prev=MaHHCN FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=@MaCN AND NgayKetThuc=DATEADD(day,-1,@Start);
  IF @Prev IS NULL THROW 52115,N'Missing predecessor; cancellation refused.',1;
  IF EXISTS(SELECT 1 FROM dbo.HOA_HONG_CHI_NHANH a JOIN dbo.HOA_HONG_CHI_NHANH b ON a.MaCN=b.MaCN AND a.MaHHCN<b.MaHHCN
   AND (a.NgayKetThuc IS NULL OR b.NgayBatDau<=a.NgayKetThuc)
   AND (b.NgayKetThuc IS NULL OR a.NgayBatDau<=b.NgayKetThuc) WHERE a.MaCN=@MaCN)
   THROW 52108,N'Overlapping history; cancellation refused.',1;
  INSERT dbo.A_LICH_SU_HUY(Loai,MaLich,MaNV,MaCN,MucTien,NgayBatDau,NgayKetThuc,NguoiThucHien,ThoiDiemUtc,LyDo)
   VALUES('Commission',@MaHHCN,NULL,@MaCN,@Money,@Start,@End,@Actor,SYSUTCDATETIME(),@LyDo);
  DELETE dbo.HOA_HONG_CHI_NHANH WHERE MaCN=@MaCN AND MaHHCN=@MaHHCN AND NgayBatDau>@D;
  IF @@ROWCOUNT<>1 THROW 52116,N'History changed; cancellation rolled back.',1;
  UPDATE dbo.HOA_HONG_CHI_NHANH SET NgayKetThuc=@End WHERE MaHHCN=@Prev;
  COMMIT;
  SELECT @MaHHCN AS MaLichDaHuy;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO

-- History is authoritative across a midnight boundary; the cache may await its job.
CREATE OR ALTER PROCEDURE dbo.a_TraCuuLuongHienTai @MaNV INT
AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.a_AdminRequireAccess N'Salary.Read',@MaNV=@MaNV;
 DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
 SELECT n.MaNV,CASE WHEN g.Cnt=1 THEN g.MucLuong END AS LuongHieuLuc,
  n.LuongCoBan AS LuongLuuSan,@D AS NgayNghiepVu,
  CONVERT(BIT,CASE WHEN g.Cnt=1 AND g.MucLuong=n.LuongCoBan THEN 1 ELSE 0 END) AS DaDongBo,
  CONVERT(VARCHAR(8),CASE WHEN g.Cnt=0 THEN 'MISSING' WHEN g.Cnt>1 THEN 'OVERLAP' ELSE 'VALID' END) AS TrangThaiLuong
 FROM dbo.NHAN_VIEN n OUTER APPLY
  (SELECT COUNT_BIG(*) AS Cnt,MIN(s.MucLuong) AS MucLuong FROM dbo.LICH_SU_LUONG s
   WHERE s.MaNV=n.MaNV AND s.NgayBatDau<=@D AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@D))g
 WHERE n.MaNV=@MaNV;
END;
GO
