-- NT35 administration. Install after the approved A DDL and salary extension.
-- No production NT24 mapping is invented here. A missing authorizer fails closed.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.a_AdminRequireAccess
 @Operation NVARCHAR(40), @MaCN INT=NULL, @MaNV INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Allowed BIT=0;
 -- NT24 must resolve trusted SESSION_CONTEXT identity and current assignments.
 -- The caller supplies targets only, never a user id, role or branch list.
 -- Do not use OBJECT_ID as a permission gate: metadata can be hidden from a
 -- low-privilege caller even when the same-owner EXEC chain is valid.
 BEGIN TRY
  EXEC dbo.nt24_AuthorizeA @Operation=@Operation,@MaCN=@MaCN,@MaNV=@MaNV,@Allowed=@Allowed OUTPUT;
 END TRY
 BEGIN CATCH
  IF ERROR_NUMBER()=2812 THROW 52000,N'NT24 authorizer is not installed; administration is disabled.',1;
  THROW;
 END CATCH;
 IF ISNULL(@Allowed,0)<>1 THROW 52001,N'Access denied by NT24.',1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_AdminLockEmployee @MaNV INT
AS
BEGIN
 SET NOCOUNT ON;
 IF @@TRANCOUNT=0 OR @MaNV IS NULL THROW 52002,N'Employee lock requires a transaction and employee id.',1;
 DECLARE @Resource NVARCHAR(255)=CONCAT(N'FitLife:PT:',CONVERT(NVARCHAR(11),@MaNV)),@rc INT;
 EXEC @rc=sys.sp_getapplock @Resource=@Resource,@LockMode='Exclusive',
  @LockOwner='Transaction',@LockTimeout=5000,@DbPrincipal='public';
 IF @rc<0 THROW 52003,N'Employee lock unavailable; retry the entire request.',1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_AdminLockBranch @MaCN INT
AS
BEGIN
 SET NOCOUNT ON;
 IF @@TRANCOUNT=0 OR @MaCN IS NULL THROW 52002,N'Branch lock requires a transaction and branch id.',1;
 DECLARE @Resource NVARCHAR(255)=CONCAT(N'FitLife:A:Branch:',CONVERT(NVARCHAR(11),@MaCN)),@rc INT;
 EXEC @rc=sys.sp_getapplock @Resource=@Resource,@LockMode='Exclusive',
  @LockOwner='Transaction',@LockTimeout=5000,@DbPrincipal='public';
 IF @rc<0 THROW 52003,N'Branch lock unavailable; retry the entire request.',1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_TraCuuChiNhanh @MaCN INT
AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.a_AdminRequireAccess N'Branch.Read',@MaCN=@MaCN;
 SELECT MaCN,TenCN,DiaChi,SDT,GioMoCua,GioDongCua,SucChua
 FROM dbo.CHI_NHANH WHERE MaCN=@MaCN;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_ThemChiNhanh
 @TenCN NVARCHAR(MAX),@DiaChi NVARCHAR(MAX),@SDT VARCHAR(MAX),
 @GioMoCua TIME(0),@GioDongCua TIME(0),@SucChua INT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52004,N'Call without an ambient transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminRequireAccess N'Branch.Create';
  -- Wide input parameters allow rejecting oversize input before truncation.
  IF @TenCN IS NULL OR LEN(LTRIM(RTRIM(@TenCN)))=0 OR DATALENGTH(@TenCN)>200
   OR @DiaChi IS NULL OR LEN(LTRIM(RTRIM(@DiaChi)))=0 OR DATALENGTH(@DiaChi)>510
   OR @SDT IS NULL OR LEN(LTRIM(RTRIM(@SDT)))=0 OR DATALENGTH(@SDT)>20
   OR @GioMoCua IS NULL OR @GioDongCua IS NULL OR @GioMoCua>=@GioDongCua
   OR @SucChua IS NULL OR @SucChua<=0 THROW 52005,N'Invalid branch fields.',1;
  INSERT dbo.CHI_NHANH(TenCN,DiaChi,SDT,GioMoCua,GioDongCua,SucChua)
   VALUES(@TenCN,@DiaChi,@SDT,@GioMoCua,@GioDongCua,@SucChua);
  DECLARE @MaCN INT=CONVERT(INT,SCOPE_IDENTITY());
  COMMIT;
  SELECT @MaCN AS MaCN;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_CapNhatChiNhanh
 @MaCN INT,@TenCN NVARCHAR(MAX),@DiaChi NVARCHAR(MAX),@SDT VARCHAR(MAX),
 @GioMoCua TIME(0),@GioDongCua TIME(0),@SucChua INT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52004,N'Call without an ambient transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminLockBranch @MaCN;
  EXEC dbo.a_AdminRequireAccess N'Branch.Update',@MaCN=@MaCN;
  IF @TenCN IS NULL OR LEN(LTRIM(RTRIM(@TenCN)))=0 OR DATALENGTH(@TenCN)>200
   OR @DiaChi IS NULL OR LEN(LTRIM(RTRIM(@DiaChi)))=0 OR DATALENGTH(@DiaChi)>510
   OR @SDT IS NULL OR LEN(LTRIM(RTRIM(@SDT)))=0 OR DATALENGTH(@SDT)>20
   OR @GioMoCua IS NULL OR @GioDongCua IS NULL OR @GioMoCua>=@GioDongCua
   OR @SucChua IS NULL OR @SucChua<=0 THROW 52005,N'Invalid branch fields.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.CHI_NHANH WHERE MaCN=@MaCN)
   THROW 52006,N'Unknown branch.',1;
  IF EXISTS(SELECT 1 FROM dbo.CHI_NHANH WHERE MaCN=@MaCN
    AND (GioMoCua<>@GioMoCua OR GioDongCua<>@GioDongCua))
  BEGIN
   DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
   IF EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT WHERE MaCN=@MaCN AND TrangThai=0 AND NgayTap>=@D
      AND (ThoiGianBatDau<@GioMoCua OR DATEADD(minute,60,CONVERT(DATETIME2(0),ThoiGianBatDau))
            >CONVERT(DATETIME2(0),@GioDongCua)))
    THROW 52008,N'Opening hours would invalidate booked PT sessions.',1;
  END;
  UPDATE dbo.CHI_NHANH SET TenCN=@TenCN,DiaChi=@DiaChi,SDT=@SDT,
    GioMoCua=@GioMoCua,GioDongCua=@GioDongCua,SucChua=@SucChua WHERE MaCN=@MaCN;
  COMMIT;
  SELECT @MaCN AS MaCN;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_TraCuuNhanVien @MaNV INT
AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.a_AdminRequireAccess N'Employee.Read',@MaNV=@MaNV;
 DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
 SELECT n.MaNV,n.HoTen,n.SDT,n.ChucVu,n.MaCNHienTai,
  CASE WHEN g.Cnt=1 THEN g.MucLuong END AS LuongHieuLuc,n.LuongCoBan AS LuongLuuSan,
  @D AS NgayNghiepVu,CONVERT(BIT,CASE WHEN g.Cnt=1 AND g.MucLuong=n.LuongCoBan THEN 1 ELSE 0 END) AS DaDongBo,
  CONVERT(VARCHAR(8),CASE WHEN g.Cnt=0 THEN 'MISSING' WHEN g.Cnt>1 THEN 'OVERLAP' ELSE 'VALID' END) AS TrangThaiLuong
 FROM dbo.NHAN_VIEN n OUTER APPLY
  (SELECT COUNT_BIG(*) AS Cnt,MIN(s.MucLuong) AS MucLuong FROM dbo.LICH_SU_LUONG s
   WHERE s.MaNV=n.MaNV AND s.NgayBatDau<=@D AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@D))g
 WHERE n.MaNV=@MaNV;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_CapNhatThongTinNhanVien
 @MaNV INT,@HoTen NVARCHAR(MAX),@SDT VARCHAR(MAX)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52004,N'Call without an ambient transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminLockEmployee @MaNV;
  EXEC dbo.a_AdminRequireAccess N'Employee.UpdateInfo',@MaNV=@MaNV;
  IF @HoTen IS NULL OR LEN(LTRIM(RTRIM(@HoTen)))=0 OR DATALENGTH(@HoTen)>200
    OR @SDT IS NULL OR LEN(LTRIM(RTRIM(@SDT)))=0 OR DATALENGTH(@SDT)>20
   THROW 52009,N'Invalid employee name or phone.',1;
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
  IF NOT EXISTS(SELECT 1 FROM dbo.NHAN_VIEN WHERE MaNV=@MaNV)
   THROW 52010,N'Unknown employee.',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV AND NgayBatDau<=@D
    AND (NgayKetThuc IS NULL OR NgayKetThuc>=@D))<>1
   THROW 52011,N'Expected exactly one current work interval.',1;
  -- Salary, position and branch are intentionally not accepted as editable fields.
  UPDATE dbo.NHAN_VIEN SET HoTen=@HoTen,SDT=@SDT WHERE MaNV=@MaNV;
  COMMIT;
  SELECT @MaNV AS MaNV;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_TraCuuLichSuCongTac @MaNV INT,@Ngay DATE=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- The NT24 adapter must authorize the entire requested history, not just today's branch.
 EXEC dbo.a_AdminRequireAccess N'Employee.WorkHistory',@MaNV=@MaNV;
 IF @Ngay IS NOT NULL AND (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC
  WHERE MaNV=@MaNV AND NgayBatDau<=@Ngay AND (NgayKetThuc IS NULL OR NgayKetThuc>=@Ngay))>1
  THROW 52012,N'Overlapping work intervals.',1;
 SELECT MaLSCT,MaNV,MaCN,NgayBatDau,NgayKetThuc FROM dbo.LICH_SU_CONG_TAC
 WHERE MaNV=@MaNV AND (@Ngay IS NULL OR (NgayBatDau<=@Ngay AND (NgayKetThuc IS NULL OR NgayKetThuc>=@Ngay)))
 ORDER BY NgayBatDau,MaLSCT;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_NghiViecNhanVien @MaNV INT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 52004,N'Call without an ambient transaction.',1;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC dbo.a_AdminLockEmployee @MaNV;
  EXEC dbo.a_AdminRequireAccess N'Employee.Retire',@MaNV=@MaNV;
  DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),
   @D1 DATE,@MaLSCT INT,@End DATE,@ChucVu NVARCHAR(30);
  SET @D1=DATEADD(day,1,@D);
  SELECT @ChucVu=ChucVu FROM dbo.NHAN_VIEN WHERE MaNV=@MaNV;
  IF @ChucVu IS NULL THROW 52010,N'Unknown employee.',1;
  IF (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV AND NgayBatDau<=@D
    AND (NgayKetThuc IS NULL OR NgayKetThuc>=@D))<>1
   THROW 52011,N'Expected exactly one current work interval.',1;
  SELECT @MaLSCT=MaLSCT,@End=NgayKetThuc FROM dbo.LICH_SU_CONG_TAC
   WHERE MaNV=@MaNV AND NgayBatDau<=@D AND (NgayKetThuc IS NULL OR NgayKetThuc>=@D);
  IF @End IS NOT NULL OR EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV AND NgayBatDau>@D)
   THROW 52013,N'A work change is already scheduled.',1;
  IF EXISTS(SELECT 1 FROM dbo.LICH_SU_CONG_TAC a JOIN dbo.LICH_SU_CONG_TAC b
    ON a.MaNV=b.MaNV AND a.MaLSCT<b.MaLSCT
    AND (a.NgayKetThuc IS NULL OR b.NgayBatDau<=a.NgayKetThuc)
    AND (b.NgayKetThuc IS NULL OR a.NgayBatDau<=b.NgayKetThuc)
    WHERE a.MaNV=@MaNV) THROW 52012,N'Overlapping work intervals.',1;
  IF @ChucVu=N'PT'
  BEGIN
   IF EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT WHERE MaNV=@MaNV AND TrangThai=0 AND NgayTap>=@D1)
   BEGIN
    SELECT MaLH,NgayTap,ThoiGianBatDau,MaCN FROM dbo.LICH_HEN_PT
     WHERE MaNV=@MaNV AND TrangThai=0 AND NgayTap>=@D1;
    THROW 52014,N'Future PT bookings prevent retirement.',1;
   END;
  END;
  IF EXISTS(SELECT 1 FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND NgayBatDau>=@D1)
   THROW 52119,N'Cancel pending salary changes explicitly before scheduling retirement.',1;
  UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc=@D WHERE MaLSCT=@MaLSCT AND NgayKetThuc IS NULL;
  IF @@ROWCOUNT<>1 THROW 52015,N'Work history changed.',1;
  COMMIT;
  SELECT @MaNV AS MaNV,@D AS NgayLamViecCuoi,@D1 AS NgayHieuLuc;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
