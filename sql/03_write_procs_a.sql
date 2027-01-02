SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.a_DieuChuyenPT @MaNV INT, @MaCNDich INT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 51200,N'Call without an ambient transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 IF @MaNV IS NULL THROW 51202,N'MaNV is required.',1;
 DECLARE @rc INT,@D DATE,@D1 DATE,@Id INT,@Old INT,@ScheduledEnd DATE,
  @Resource NVARCHAR(255)=CONCAT(N'FitLife:PT:',CONVERT(NVARCHAR(11),@MaNV));
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC @rc=sys.sp_getapplock @Resource=@Resource,@LockMode='Exclusive',
       @LockOwner='Transaction',@LockTimeout=5000,@DbPrincipal='public';
  IF @rc<0 THROW 51201,N'PT lock unavailable (timeout/cancel/deadlock); transaction rolled back.',1;
  SET @D=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
  SET @D1=DATEADD(day,1,@D);
  -- Mọi chức vụ đều điều chuyển được; chỉ PT mới có lịch để kiểm tra vướng.
  IF NOT EXISTS(SELECT 1 FROM dbo.NHAN_VIEN WHERE MaNV=@MaNV)
   THROW 51202,N'Unknown employee.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.CHI_NHANH WHERE MaCN=@MaCNDich)
   THROW 51203,N'Unknown destination.',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV
      AND NgayBatDau<=@D AND (NgayKetThuc IS NULL OR NgayKetThuc>=@D))<>1
   THROW 51204,N'Expected exactly one current interval.',1;
  -- Use the same inclusive coverage predicate as the cardinality check above.
  SELECT @Id=MaLSCT,@Old=MaCN,@ScheduledEnd=NgayKetThuc
   FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV AND NgayBatDau<=@D
    AND (NgayKetThuc IS NULL OR NgayKetThuc>=@D);
  -- QT-A03/A09: do not replace a previously scheduled transfer/resignation.
  IF @ScheduledEnd IS NOT NULL
   THROW 51205,N'Current interval must be open; a scheduled end already exists.',1;
  IF EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV
       AND (NgayBatDau>@D OR (NgayKetThuc IS NOT NULL AND NgayKetThuc>=@D)))
   THROW 51205,N'Pending change exists.',1;
  IF EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC a JOIN dbo.LICH_SU_CONG_TAC b
     ON a.MaNV=b.MaNV AND a.MaLSCT<b.MaLSCT
     AND (a.NgayKetThuc IS NULL OR b.NgayBatDau<=a.NgayKetThuc)
     AND (b.NgayKetThuc IS NULL OR a.NgayBatDau<=b.NgayKetThuc)
     WHERE a.MaNV=@MaNV) THROW 51206,N'Overlapping history.',1;
  IF @Id IS NULL OR @Old IS NULL
   THROW 51204,N'Current interval could not be resolved.',1;
  IF @Old=@MaCNDich THROW 51207,N'Destination equals current branch.',1;
  IF EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT WHERE MaNV=@MaNV AND TrangThai=0
      AND NgayTap>=@D1 AND MaCN<>@MaCNDich)
  BEGIN
   SELECT MaLH,NgayTap,ThoiGianBatDau,MaCN FROM dbo.LICH_HEN_PT
    WHERE MaNV=@MaNV AND TrangThai=0 AND NgayTap>=@D1 AND MaCN<>@MaCNDich;
   THROW 51208,N'Conflicting future bookings.',1;
  END;
  UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc=@D WHERE MaLSCT=@Id AND NgayKetThuc IS NULL;
  IF @@ROWCOUNT<>1 THROW 51209,N'History changed.',1;
  INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau,NgayKetThuc) VALUES(@MaNV,@MaCNDich,@D1,NULL);
  COMMIT;
  SELECT @MaNV AS MaNV,@Old AS MaCNCu,@MaCNDich AS MaCNMoi,@D1 AS NgayHieuLuc;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_DongBoChiNhanh
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 51300,N'Call without an ambient transaction.',1;
 IF (2 & @@OPTIONS)=2 THROW 52004,N'Batch discovery requires IMPLICIT_TRANSACTIONS OFF.',1;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
 SELECT MaNV INTO #A35BranchEmployeeSet FROM dbo.NHAN_VIEN;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 DECLARE @rc INT,@D DATE,@U INT,@MaNV INT,@Resource NVARCHAR(255);
 BEGIN TRY
  BEGIN TRANSACTION;
  -- Discovery was autocommit. No NHAN_VIEN KEY locks are held while waiting for PT locks.
  DECLARE PTLocks CURSOR LOCAL STATIC READ_ONLY FOR
    SELECT MaNV FROM #A35BranchEmployeeSet ORDER BY MaNV;
  OPEN PTLocks;
  FETCH NEXT FROM PTLocks INTO @MaNV;
  WHILE @@FETCH_STATUS=0
  BEGIN
   SET @Resource=CONCAT(N'FitLife:PT:',CONVERT(NVARCHAR(11),@MaNV));
   EXEC @rc=sys.sp_getapplock @Resource=@Resource,@LockMode='Exclusive',
      @LockOwner='Transaction',@LockTimeout=5000,@DbPrincipal='public';
   IF @rc<0 THROW 51301,N'Employee lock unavailable; entire synchronization rolled back.',1;
   FETCH NEXT FROM PTLocks INTO @MaNV;
  END;
  CLOSE PTLocks;
  DEALLOCATE PTLocks;
  IF EXISTS(SELECT MaNV FROM dbo.NHAN_VIEN EXCEPT SELECT MaNV FROM #A35BranchEmployeeSet)
   OR EXISTS(SELECT MaNV FROM #A35BranchEmployeeSet EXCEPT SELECT MaNV FROM dbo.NHAN_VIEN)
   THROW 51301,N'Employee set changed; retry entire branch synchronization.',1;
  SET @D=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
  SELECT n.MaNV,g.Cnt,CASE WHEN g.Cnt=1 THEN g.MaCN ELSE NULL END AS MaCNMoi
  INTO #DeXuat FROM dbo.NHAN_VIEN n
  OUTER APPLY(SELECT COUNT_BIG(*) AS Cnt,MIN(s.MaCN) AS MaCN FROM dbo.LICH_SU_CONG_TAC s
    WHERE s.MaNV=n.MaNV AND s.NgayBatDau<=@D AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@D))g;
  IF EXISTS(SELECT 1 FROM #DeXuat WHERE Cnt>1) THROW 51302,N'Overlapping current intervals; no synchronization performed.',1;
  UPDATE n SET MaCNHienTai=d.MaCNMoi FROM dbo.NHAN_VIEN n JOIN #DeXuat d ON n.MaNV=d.MaNV
    WHERE n.MaCNHienTai<>d.MaCNMoi OR (n.MaCNHienTai IS NULL AND d.MaCNMoi IS NOT NULL)
      OR (n.MaCNHienTai IS NOT NULL AND d.MaCNMoi IS NULL);
  SET @U=@@ROWCOUNT;
  COMMIT;
  SELECT @D AS NgayDongBo,@U AS SoDongThayDoi;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
