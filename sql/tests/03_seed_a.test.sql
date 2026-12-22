-- Independent validation; same A.Dataset / A.ReferenceDate context as the generator.
-- Optional A.ReplicaDatabase: a separately generated DB to compare all column values.
SET NOCOUNT ON;
DROP TABLE IF EXISTS #Violations,#WorkErrors,#RateErrors,#Current,#Counts;
DECLARE @Dataset NVARCHAR(20)=CONVERT(NVARCHAR(20),SESSION_CONTEXT(N'A.Dataset')),
 @Ref DATE=TRY_CONVERT(DATE,CONVERT(NVARCHAR(30),SESSION_CONTEXT(N'A.ReferenceDate'))),
 @Replica SYSNAME=CONVERT(SYSNAME,SESSION_CONTEXT(N'A.ReplicaDatabase'));
IF @Dataset IS NULL OR @Dataset NOT IN(N'Realistic',N'Large') OR @Ref IS NULL
 THROW 51920,N'Validation requires dataset and reference date.',1;
DECLARE @Scale INT=CASE @Dataset WHEN N'Large' THEN 100 ELSE 1 END;
IF (SELECT COUNT_BIG(*) FROM dbo.CHI_NHANH)<>12
 OR (SELECT COUNT_BIG(*) FROM dbo.NHAN_VIEN)<>700*@Scale
 OR (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC)<>1000*@Scale
 OR (SELECT COUNT_BIG(*) FROM dbo.HOA_HONG_CHI_NHANH)<>24
 THROW 51921,N'Incorrect row counts.',1;
IF (SELECT COUNT(*) FROM sys.key_constraints WHERE parent_object_id IN
 (OBJECT_ID('dbo.CHI_NHANH'),OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND type='PK')<>4
 OR (SELECT COUNT(*) FROM sys.key_constraints WHERE parent_object_id IN
 (OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND type='UQ')<>2
 THROW 51922,N'Missing approved keys.',1;
IF (SELECT COUNT(*) FROM sys.check_constraints WHERE parent_object_id IN
 (OBJECT_ID('dbo.CHI_NHANH'),OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND is_disabled=0 AND is_not_trusted=0)<>7
 OR (SELECT COUNT(*) FROM sys.foreign_keys WHERE parent_object_id IN
 (OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND is_disabled=0 AND is_not_trusted=0)<>4
 OR EXISTS(SELECT 1 FROM sys.indexes WHERE object_id IN
 (OBJECT_ID('dbo.CHI_NHANH'),OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH')) AND is_unique=1 AND is_disabled=1)
 THROW 51923,N'Constraints/unique indexes must be enabled and trusted.',1;
CREATE TABLE #Violations([Table] NVARCHAR(512),[Constraint] NVARCHAR(512),[Where] NVARCHAR(MAX));
INSERT #Violations EXEC(N'DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS, NO_INFOMSGS');
IF EXISTS(SELECT 1 FROM #Violations) THROW 51924,N'CHECK/FK violation.',1;
IF EXISTS(SELECT MaNV,NgayBatDau FROM dbo.LICH_SU_CONG_TAC GROUP BY MaNV,NgayBatDau HAVING COUNT_BIG(*)>1)
 OR EXISTS(SELECT MaCN,NgayBatDau FROM dbo.HOA_HONG_CHI_NHANH GROUP BY MaCN,NgayBatDau HAVING COUNT_BIG(*)>1)
 THROW 51925,N'Duplicate alternate key.',1;
;WITH Ranges AS
 (SELECT NgayBatDau,MAX(ISNULL(NgayKetThuc,CONVERT(DATE,'99991231'))) OVER
   (PARTITION BY MaNV ORDER BY NgayBatDau,MaLSCT ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS PreviousEnd
  FROM dbo.LICH_SU_CONG_TAC)
SELECT COUNT_BIG(*) AS Errors INTO #WorkErrors FROM Ranges WHERE PreviousEnd>=NgayBatDau;
IF EXISTS(SELECT 1 FROM #WorkErrors WHERE Errors>0) THROW 51926,N'Overlapping work intervals.',1;
;WITH Ranges AS
 (SELECT NgayBatDau,MAX(ISNULL(NgayKetThuc,CONVERT(DATE,'99991231'))) OVER
  (PARTITION BY MaCN ORDER BY NgayBatDau,MaHHCN ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS PreviousEnd
 FROM dbo.HOA_HONG_CHI_NHANH)
SELECT COUNT_BIG(*) AS Errors INTO #RateErrors FROM Ranges WHERE PreviousEnd>=NgayBatDau;
IF EXISTS(SELECT 1 FROM #RateErrors WHERE Errors>0) THROW 51927,N'Overlapping rate intervals.',1;
SELECT n.MaNV,n.MaCNHienTai,g.Cnt,g.MaCN INTO #Current
FROM dbo.NHAN_VIEN n OUTER APPLY
 (SELECT COUNT_BIG(*) AS Cnt,MIN(s.MaCN) AS MaCN FROM dbo.LICH_SU_CONG_TAC s
  WHERE s.MaNV=n.MaNV AND s.NgayBatDau<=@Ref AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@Ref))g;
IF EXISTS(SELECT 1 FROM #Current WHERE Cnt>1 OR MaCNHienTai<>MaCN
 OR (MaCNHienTai IS NULL AND MaCN IS NOT NULL) OR (MaCNHienTai IS NOT NULL AND MaCN IS NULL))
 THROW 51928,N'MaCNHienTai differs from reference-date history.',1;
IF EXISTS(SELECT n.MaNV FROM dbo.NHAN_VIEN n LEFT JOIN dbo.LICH_SU_CONG_TAC s ON s.MaNV=n.MaNV
 GROUP BY n.MaNV HAVING COUNT(s.MaLSCT)=0)
 THROW 51929,N'Employee without work history.',1;
IF (SELECT COUNT(*) FROM dbo.NHAN_VIEN WHERE ChucVu=N'PT')<>520*@Scale
 OR (SELECT COUNT(*) FROM dbo.NHAN_VIEN WHERE ChucVu=N'Lễ tân')<>90*@Scale
 OR (SELECT COUNT(*) FROM dbo.NHAN_VIEN WHERE ChucVu=N'Nhân viên bán hàng')<>60*@Scale
 OR (SELECT COUNT(*) FROM dbo.NHAN_VIEN WHERE ChucVu=N'Quản lý chi nhánh')<>30*@Scale
 OR (SELECT COUNT(*) FROM #Current WHERE Cnt=0)<>70*@Scale
 THROW 51930,N'Unexpected role/current-state distribution.',1;
SELECT MaNV,COUNT_BIG(*) AS Intervals INTO #Counts FROM dbo.LICH_SU_CONG_TAC GROUP BY MaNV;
IF (SELECT COUNT(*) FROM #Counts WHERE Intervals=1)<>500*@Scale
 OR (SELECT COUNT(*) FROM #Counts WHERE Intervals=2)<>100*@Scale
 OR (SELECT COUNT(*) FROM #Counts WHERE Intervals=3)<>100*@Scale
 THROW 51931,N'Unexpected interval-count distribution.',1;
IF EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC s JOIN dbo.NHAN_VIEN n ON n.MaNV=s.MaNV
 WHERE s.NgayBatDau>@Ref) THROW 51932,N'Future work interval in this dataset.',1;
-- Verify rate coverage for every historical day without enumerating all dates.
IF EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC s WHERE NOT EXISTS
 (SELECT 1 FROM dbo.HOA_HONG_CHI_NHANH h WHERE h.MaCN=s.MaCN AND h.NgayBatDau<=s.NgayBatDau))
 OR EXISTS(SELECT 1 FROM dbo.CHI_NHANH c WHERE
 (SELECT COUNT(*) FROM dbo.HOA_HONG_CHI_NHANH h WHERE h.MaCN=c.MaCN)<>2)
 OR EXISTS(SELECT 1 FROM dbo.HOA_HONG_CHI_NHANH a JOIN dbo.HOA_HONG_CHI_NHANH b
  ON a.MaCN=b.MaCN AND a.NgayBatDau<b.NgayBatDau
  WHERE a.NgayKetThuc IS NULL OR DATEADD(day,1,a.NgayKetThuc)<>b.NgayBatDau)
 OR EXISTS(SELECT 1 FROM dbo.CHI_NHANH c WHERE NOT EXISTS
  (SELECT 1 FROM dbo.HOA_HONG_CHI_NHANH h WHERE h.MaCN=c.MaCN AND h.NgayKetThuc IS NULL))
 THROW 51933,N'Rate coverage/gap violation.',1;
IF @Replica IS NOT NULL
BEGIN
 IF @Replica=DB_NAME() OR DB_ID(@Replica) IS NULL OR @Replica NOT LIKE N'FitLife[_]A59[_]%'
  THROW 51934,N'Replica must be another prepared A59 test DB.',1;
 DECLARE @sql NVARCHAR(MAX)=N'';
 SELECT @sql=@sql+N'IF EXISTS(SELECT * FROM dbo.'+QUOTENAME(t)+N' EXCEPT SELECT * FROM '
  +QUOTENAME(@Replica)+N'.dbo.'+QUOTENAME(t)+N') OR EXISTS(SELECT * FROM '+QUOTENAME(@Replica)
  +N'.dbo.'+QUOTENAME(t)+N' EXCEPT SELECT * FROM dbo.'+QUOTENAME(t)
  +N') THROW 51935,N''Reproduction mismatch: '+t+N''',1;'
 FROM(VALUES(N'CHI_NHANH'),(N'NHAN_VIEN'),(N'LICH_SU_CONG_TAC'),(N'HOA_HONG_CHI_NHANH'))v(t);
 EXEC sys.sp_executesql @sql;
END;
SELECT N'PASS' AS ValidationResult,@Dataset AS Dataset,@Ref AS ReferenceDate;
SELECT N'CHI_NHANH' AS TableName,COUNT_BIG(*) AS Rows FROM dbo.CHI_NHANH UNION ALL
 SELECT N'NHAN_VIEN',COUNT_BIG(*) FROM dbo.NHAN_VIEN UNION ALL
 SELECT N'LICH_SU_CONG_TAC',COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC UNION ALL
 SELECT N'HOA_HONG_CHI_NHANH',COUNT_BIG(*) FROM dbo.HOA_HONG_CHI_NHANH;
SELECT ChucVu,COUNT_BIG(*) AS Employees FROM dbo.NHAN_VIEN GROUP BY ChucVu;
SELECT MaCNHienTai,ChucVu,COUNT_BIG(*) AS Employees FROM dbo.NHAN_VIEN GROUP BY MaCNHienTai,ChucVu ORDER BY MaCNHienTai,ChucVu;
SELECT CASE WHEN Cnt=0 THEN N'Đã nghỉ' ELSE N'Đang làm' END AS State,COUNT_BIG(*) AS Employees
 FROM #Current GROUP BY CASE WHEN Cnt=0 THEN N'Đã nghỉ' ELSE N'Đang làm' END;
SELECT Intervals,COUNT_BIG(*) AS Employees FROM #Counts GROUP BY Intervals ORDER BY Intervals;
SELECT COUNT_BIG(*) AS TransferredEmployees FROM #Counts WHERE Intervals>1;
