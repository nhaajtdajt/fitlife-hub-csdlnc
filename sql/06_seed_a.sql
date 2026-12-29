-- SQL Server 2022. Run in a deliberately prepared, empty FitLife_A59_* or FitLife_Demo* DB.
-- Set session context A.Dataset, A.Seed, A.ReferenceDate, A.TargetDatabase first.
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @Dataset NVARCHAR(20)=CONVERT(NVARCHAR(20),SESSION_CONTEXT(N'A.Dataset')),
 @Seed BIGINT=TRY_CONVERT(BIGINT,SESSION_CONTEXT(N'A.Seed')),
 @Ref DATE=TRY_CONVERT(DATE,CONVERT(NVARCHAR(30),SESSION_CONTEXT(N'A.ReferenceDate'))),
 @Target SYSNAME=CONVERT(SYSNAME,SESSION_CONTEXT(N'A.TargetDatabase'));
IF @@TRANCOUNT<>0 THROW 51900,N'Run seed in an independent transaction.',1;
IF (DB_NAME() NOT LIKE N'FitLife[_]A59[_]%' AND DB_NAME() NOT LIKE N'FitLife[_]Demo%') OR @Target IS NULL OR @Target<>DB_NAME()
 THROW 51901,N'Target must be a confirmed FitLife_A59_* or FitLife_Demo* database.',1;
IF @Dataset IS NULL OR @Dataset NOT IN(N'Realistic',N'Large') OR @Seed IS NULL
 OR @Seed NOT BETWEEN 0 AND 2147483647 OR @Ref IS NULL OR @Ref<'20010101' OR @Ref>'99980101'
 THROW 51902,N'Invalid dataset, integer seed or reference date.',1;
IF OBJECT_ID(N'dbo.CHI_NHANH',N'U') IS NULL OR OBJECT_ID(N'dbo.NHAN_VIEN',N'U') IS NULL
 OR OBJECT_ID(N'dbo.LICH_SU_CONG_TAC',N'U') IS NULL OR OBJECT_ID(N'dbo.HOA_HONG_CHI_NHANH',N'U') IS NULL
 THROW 51903,N'Install the approved A DDL first.',1;
IF (SELECT COUNT(*) FROM sys.key_constraints WHERE parent_object_id IN
 (OBJECT_ID('dbo.CHI_NHANH'),OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND type='PK')<>4
 OR (SELECT COUNT(*) FROM sys.key_constraints WHERE parent_object_id IN
 (OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND type='UQ')<>2
 OR (SELECT COUNT(*) FROM sys.check_constraints WHERE parent_object_id IN
 (OBJECT_ID('dbo.CHI_NHANH'),OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')))<>7
 OR (SELECT COUNT(*) FROM sys.foreign_keys WHERE parent_object_id IN
 (OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')))<>4
 OR EXISTS(SELECT 1 FROM sys.indexes WHERE object_id IN
 (OBJECT_ID('dbo.CHI_NHANH'),OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND is_unique=1 AND is_disabled=1)
 THROW 51904,N'Approved keys/constraints must be installed and enabled.',1;
IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id IN
 (OBJECT_ID('dbo.CHI_NHANH'),OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND (is_disabled=1 OR is_not_trusted=1))
 OR EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id IN
 (OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND (is_disabled=1 OR is_not_trusted=1))
 THROW 51904,N'Constraints must remain enabled and trusted.',1;
DROP TABLE IF EXISTS #A59_Employees,#A59_History;
DECLARE @Scale INT=CASE @Dataset WHEN N'Large' THEN 100 ELSE 1 END,
 @Month DATE=DATEFROMPARTS(YEAR(@Ref),MONTH(@Ref),1),@Start DATE,@T1 DATE,@T2 DATE;
SELECT @Start=DATEADD(month,-12,@Month),@T1=DATEADD(day,15,DATEADD(month,-2,@Month)),
 @T2=DATEADD(day,15,DATEADD(month,-1,@Month));
BEGIN TRY
 BEGIN TRANSACTION;
 -- Coarse table locks are limited to isolated seeding, not the production PT protocol.
 IF EXISTS(SELECT 1 FROM dbo.CHI_NHANH WITH(TABLOCKX,HOLDLOCK))
 OR EXISTS(SELECT 1 FROM dbo.NHAN_VIEN WITH(TABLOCKX,HOLDLOCK))
 OR EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC WITH(TABLOCKX,HOLDLOCK))
 OR EXISTS(SELECT 1 FROM dbo.HOA_HONG_CHI_NHANH WITH(TABLOCKX,HOLDLOCK))
  THROW 51905,N'A tables already contain data; prepare another empty test DB. Nothing deleted.',1;
 ;WITH Digits AS(SELECT n FROM(VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9))d(n)),
 Numbers AS(SELECT ROW_NUMBER() OVER(ORDER BY a.n,b.n,c.n,d.n,e.n) AS n
  FROM Digits a CROSS JOIN Digits b CROSS JOIN Digits c CROSS JOIN Digits d CROSS JOIN Digits e)
 SELECT CONVERT(INT,n) AS n,CASE WHEN n<=520*@Scale THEN N'PT'
   WHEN n<=610*@Scale THEN N'Lễ tân' WHEN n<=670*@Scale THEN N'Nhân viên bán hàng'
   ELSE N'Quản lý chi nhánh' END AS ChucVu,
  CONVERT(INT,(n-1+@Seed%12)%12+1) AS FirstCN,
  CASE WHEN n<=100*@Scale THEN 3 WHEN n<=200*@Scale THEN 2 ELSE 1 END AS Intervals,
  CASE WHEN n%10=0 THEN 1 ELSE 0 END AS Retired
 INTO #A59_Employees FROM Numbers WHERE n<=700*@Scale;
 SELECT ROW_NUMBER() OVER(ORDER BY e.n,v.k) AS Id,e.n AS MaNV,
  (e.FirstCN-1+v.k)%12+1 AS MaCN,
  CASE WHEN v.k=0 THEN @Start WHEN e.Intervals=3 AND v.k=1 THEN @T1 ELSE @T2 END AS NgayBatDau,
  CASE WHEN v.k<e.Intervals-1 THEN DATEADD(day,-1,CASE WHEN e.Intervals=3 AND v.k=0 THEN @T1 ELSE @T2 END)
       WHEN e.Retired=1 THEN DATEADD(day,-1,@Month) ELSE NULL END AS NgayKetThuc
 INTO #A59_History FROM #A59_Employees e CROSS JOIN(VALUES(0),(1),(2))v(k) WHERE v.k<e.Intervals;
 SET IDENTITY_INSERT dbo.CHI_NHANH ON;
 INSERT dbo.CHI_NHANH(MaCN,TenCN,DiaChi,SDT,GioMoCua,GioDongCua,SucChua)
 SELECT n,CONCAT(N'Chi nhánh mô phỏng ',n),CONCAT(N'Địa chỉ giả lập CN ',n),
  CONCAT('TEST-CN-',n),CONVERT(TIME(0),'06:00'),CONVERT(TIME(0),'22:00'),100+(n*17+@Seed)%201
 FROM #A59_Employees WHERE n<=12;
 SET IDENTITY_INSERT dbo.CHI_NHANH OFF;
 SET IDENTITY_INSERT dbo.NHAN_VIEN ON;
 INSERT dbo.NHAN_VIEN(MaNV,HoTen,SDT,ChucVu,MaCNHienTai,LuongCoBan)
 SELECT e.n,CONCAT(N'Nhân viên mô phỏng ',e.n),CONCAT('TEST',RIGHT(CONCAT('000000',e.n),6)),e.ChucVu,h.MaCN,
  CONVERT(BIGINT,CASE e.ChucVu WHEN N'PT' THEN 9000000 WHEN N'Lễ tân' THEN 7000000
    WHEN N'Nhân viên bán hàng' THEN 7500000 ELSE 18000000 END)+((CONVERT(BIGINT,e.n)*48271+@Seed)%8)*500000
 FROM #A59_Employees e LEFT JOIN #A59_History h ON h.MaNV=e.n AND h.NgayBatDau<=@Ref
  AND (h.NgayKetThuc IS NULL OR h.NgayKetThuc>=@Ref);
 SET IDENTITY_INSERT dbo.NHAN_VIEN OFF;
 SET IDENTITY_INSERT dbo.LICH_SU_CONG_TAC ON;
 INSERT dbo.LICH_SU_CONG_TAC(MaLSCT,MaNV,MaCN,NgayBatDau,NgayKetThuc)
 SELECT CONVERT(INT,Id),MaNV,MaCN,NgayBatDau,NgayKetThuc FROM #A59_History;
 SET IDENTITY_INSERT dbo.LICH_SU_CONG_TAC OFF;
 SET IDENTITY_INSERT dbo.HOA_HONG_CHI_NHANH ON;
 INSERT dbo.HOA_HONG_CHI_NHANH(MaHHCN,MaCN,NgayBatDau,NgayKetThuc,MucHoaHongMoiBuoi)
 SELECT (c.MaCN-1)*2+v.k+1,c.MaCN,CASE v.k WHEN 0 THEN @Start ELSE @T2 END,
  CASE v.k WHEN 0 THEN DATEADD(day,-1,@T2) ELSE NULL END,
  CONVERT(BIGINT,80000+((c.MaCN*7919+@Seed)%7)*10000+v.k*10000)
 FROM dbo.CHI_NHANH c CROSS JOIN(VALUES(0),(1))v(k);
 SET IDENTITY_INSERT dbo.HOA_HONG_CHI_NHANH OFF;
 COMMIT;
 SELECT @Dataset AS Dataset,@Seed AS Seed,@Ref AS ReferenceDate,
  12 AS Branches,700*@Scale AS Employees,1000*@Scale AS HistoryRows,24 AS RateRows;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK;
 SET IDENTITY_INSERT dbo.CHI_NHANH OFF;
 SET IDENTITY_INSERT dbo.NHAN_VIEN OFF;
 SET IDENTITY_INSERT dbo.LICH_SU_CONG_TAC OFF;
 SET IDENTITY_INSERT dbo.HOA_HONG_CHI_NHANH OFF;
 THROW;
END CATCH;
