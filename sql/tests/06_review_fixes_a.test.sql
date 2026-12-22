-- R04/R05/R06 fixtures only, after the 53 original checks, same isolated DB.
IF DB_NAME() NOT LIKE N'FitLife[_]A35[_]Test[_]%' THROW 52900,N'Isolated review-fix DB required.',1;
SET NOCOUNT ON;
EXEC sys.sp_set_session_context N'UserId',6;
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
DECLARE @Before NVARCHAR(MAX),@After NVARCHAR(MAX),@Actual NVARCHAR(MAX);
EXEC dbo.a35_HistorySnapshot @Before OUTPUT;
EXEC dbo.a_KhoiTaoLichSuLuong @D;
EXEC dbo.a35_HistorySnapshot @After OUTPUT;
SELECT @Actual=CONCAT(CASE WHEN @Before=@After THEN 1 ELSE 0 END,';',(SELECT COUNT(*) FROM dbo.A_LUONG_CHUYEN_DOI));
EXEC dbo.a35_Assert N'R04 valid rerun accepts unchanged managed baseline',N'1;1',@Actual;
UPDATE dbo.LICH_SU_LUONG SET NgayBatDau=DATEADD(day,-2,@D),NgayKetThuc=DATEADD(day,-1,@D) WHERE MaNV=102;
EXEC dbo.a35_HistoryError N'R04 no effective salary rejected unchanged',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52103;
UPDATE dbo.LICH_SU_LUONG SET NgayBatDau=@D,NgayKetThuc=NULL WHERE MaNV=102;
INSERT dbo.LICH_SU_LUONG(MaNV,MucLuong,NgayBatDau,NgayKetThuc) VALUES(102,1,DATEADD(day,-1,@D),@D);
EXEC dbo.a35_HistoryError N'R04 two effective salaries rejected unchanged',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52103;
DELETE dbo.LICH_SU_LUONG WHERE MaNV=102 AND NgayBatDau=DATEADD(day,-1,@D);
SELECT * INTO #SavedSalary103 FROM dbo.LICH_SU_LUONG WHERE MaNV=103;
DELETE dbo.LICH_SU_LUONG WHERE MaNV=103;
EXEC dbo.a35_HistoryError N'R04 missing employee history rejected unchanged',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52103;
SET IDENTITY_INSERT dbo.LICH_SU_LUONG ON;
INSERT dbo.LICH_SU_LUONG(MaLSL,MaNV,MucLuong,NgayBatDau,NgayKetThuc) SELECT MaLSL,MaNV,MucLuong,NgayBatDau,NgayKetThuc FROM #SavedSalary103;
SET IDENTITY_INSERT dbo.LICH_SU_LUONG OFF;
DROP TABLE #SavedSalary103;
UPDATE dbo.LICH_SU_LUONG SET NgayKetThuc=DATEADD(day,1,@D) WHERE MaNV=102;
INSERT dbo.LICH_SU_LUONG(MaNV,MucLuong,NgayBatDau,NgayKetThuc) VALUES(102,16000000,DATEADD(day,3,@D),NULL);
EXEC dbo.a35_HistoryError N'R04 future gap rejected unchanged',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52103;
DELETE dbo.LICH_SU_LUONG WHERE MaNV=102 AND NgayBatDau=DATEADD(day,3,@D);
UPDATE dbo.LICH_SU_LUONG SET NgayKetThuc=NULL,NgayBatDau=DATEADD(day,-1,@D) WHERE MaNV=102;
EXEC dbo.a35_HistoryError N'R04 wrong baseline date rejected unchanged',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52103;
UPDATE dbo.LICH_SU_LUONG SET NgayBatDau=@D WHERE MaNV=102;
GO
-- Invalid/null source values exist ONLY in this deliberately altered test fixture.
ALTER TABLE dbo.NHAN_VIEN DROP CONSTRAINT CK_NHAN_VIEN_LuongCoBan;
ALTER TABLE dbo.NHAN_VIEN ALTER COLUMN LuongCoBan BIGINT NULL;
UPDATE dbo.NHAN_VIEN SET LuongCoBan=NULL WHERE MaNV=102;
EXEC dbo.a35_HistoryError N'R04 NULL employee salary rejected unchanged',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52103;
UPDATE dbo.NHAN_VIEN SET LuongCoBan=16000000 WHERE MaNV=102;
ALTER TABLE dbo.NHAN_VIEN ALTER COLUMN LuongCoBan BIGINT NOT NULL;
ALTER TABLE dbo.NHAN_VIEN WITH CHECK ADD CONSTRAINT CK_NHAN_VIEN_LuongCoBan CHECK(LuongCoBan>=0);
ALTER TABLE dbo.LICH_SU_LUONG DROP CONSTRAINT CK_LICH_SU_LUONG_MucLuong;
ALTER TABLE dbo.LICH_SU_LUONG ALTER COLUMN MucLuong BIGINT NULL;
UPDATE dbo.LICH_SU_LUONG SET MucLuong=NULL WHERE MaNV=102;
EXEC dbo.a35_HistoryError N'R04 NULL history amount rejected unchanged',N'DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time'');EXEC dbo.a_KhoiTaoLichSuLuong @D',52103;
UPDATE dbo.LICH_SU_LUONG SET MucLuong=16000000 WHERE MaNV=102;
ALTER TABLE dbo.LICH_SU_LUONG ALTER COLUMN MucLuong BIGINT NOT NULL;
ALTER TABLE dbo.LICH_SU_LUONG WITH CHECK ADD CONSTRAINT CK_LICH_SU_LUONG_MucLuong CHECK(MucLuong>=0);
GO
CREATE PROCEDURE dbo.a35_CompareSalaryOutputs @Test NVARCHAR(150),@Expected NVARCHAR(MAX)
AS
BEGIN
 DECLARE @Profile TABLE(MaNV INT,HoTen NVARCHAR(100),SDT VARCHAR(20),ChucVu NVARCHAR(30),MaCNHienTai INT,
  LuongHieuLuc BIGINT,LuongLuuSan BIGINT,NgayNghiepVu DATE,DaDongBo BIT,TrangThaiLuong VARCHAR(8));
 DECLARE @Salary TABLE(MaNV INT,LuongHieuLuc BIGINT,LuongLuuSan BIGINT,NgayNghiepVu DATE,DaDongBo BIT,TrangThaiLuong VARCHAR(8));
 INSERT @Profile EXEC dbo.a_TraCuuNhanVien 102;
 INSERT @Salary EXEC dbo.a_TraCuuLuongHienTai 102;
 DECLARE @Actual NVARCHAR(MAX),@Same BIT;
 SET @Same=CASE WHEN NOT EXISTS(SELECT MaNV,LuongHieuLuc,LuongLuuSan,NgayNghiepVu,DaDongBo,TrangThaiLuong FROM @Profile
  EXCEPT SELECT * FROM @Salary) AND NOT EXISTS(SELECT * FROM @Salary EXCEPT SELECT MaNV,LuongHieuLuc,LuongLuuSan,NgayNghiepVu,DaDongBo,TrangThaiLuong FROM @Profile) THEN 1 ELSE 0 END;
 SELECT @Actual=CONCAT(COALESCE(CONVERT(VARCHAR(30),LuongHieuLuc),'NULL'),';',LuongLuuSan,';',DaDongBo,';',TrangThaiLuong,';',@Same)
  FROM @Profile;
 EXEC dbo.a35_Assert @Test,@Expected,@Actual;
END;
GO
EXEC sys.sp_set_session_context N'UserId',2;
EXEC dbo.a35_CompareSalaryOutputs N'R05 synced salary contracts agree',N'16000000;16000000;1;VALID;1';
UPDATE dbo.NHAN_VIEN SET LuongCoBan=1 WHERE MaNV=102;
EXEC dbo.a35_CompareSalaryOutputs N'R05 stale cache never masquerades as effective salary',N'16000000;1;0;VALID;1';
UPDATE dbo.NHAN_VIEN SET LuongCoBan=16000000 WHERE MaNV=102;
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
UPDATE dbo.LICH_SU_LUONG SET NgayBatDau=DATEADD(day,1,@D) WHERE MaNV=102;
EXEC dbo.a35_CompareSalaryOutputs N'R05 missing history returns NULL effective amount and warning',N'NULL;16000000;0;MISSING;1';
UPDATE dbo.LICH_SU_LUONG SET NgayBatDau=@D WHERE MaNV=102;
INSERT dbo.LICH_SU_LUONG(MaNV,MucLuong,NgayBatDau,NgayKetThuc) VALUES(102,1,DATEADD(day,-1,@D),@D);
EXEC dbo.a35_CompareSalaryOutputs N'R05 overlap returns NULL effective amount and warning',N'NULL;16000000;0;OVERLAP;1';
DELETE dbo.LICH_SU_LUONG WHERE MaNV=102 AND NgayBatDau=DATEADD(day,-1,@D);
-- Planned end fixture: last working day D+8, retirement effective D+9.
EXEC dbo.a_TiepNhanNhanVien N'R06 planned','TEST-R06',N'PT',10000000,1;
DECLARE @MaNV INT=(SELECT MaNV FROM dbo.NHAN_VIEN WHERE HoTen=N'R06 planned'),@Sql NVARCHAR(MAX),@Start DATE=DATEADD(day,5,@D),@Salary INT,@Actual NVARCHAR(MAX);
UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc=DATEADD(day,8,@D) WHERE MaNV=@MaNV;
EXEC dbo.a_LenLichLuong @MaNV,11000000,@Start;
SELECT @Salary=MaLSL FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND NgayBatDau=@Start;
SELECT @Actual=CONVERT(VARCHAR(10),COUNT(*)) FROM dbo.LICH_SU_LUONG WHERE MaLSL=@Salary AND NgayBatDau=@Start;
EXEC dbo.a35_Assert N'R06 salary before planned retirement permitted',N'1',@Actual;
EXEC dbo.a_HuyLichLuong @MaNV,@Salary,N'Explicit reset for retirement boundary tests';
SET @Sql=CONCAT(N'DECLARE @Start DATE=DATEADD(day,9,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time''));EXEC dbo.a_LenLichLuong ',@MaNV,N',11000000,@Start;');
EXEC dbo.a35_HistoryError N'R06 salary on retirement effective day refused',@Sql,52118;
SET @Sql=CONCAT(N'DECLARE @Start DATE=DATEADD(day,10,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time''));EXEC dbo.a_LenLichLuong ',@MaNV,N',11000000,@Start;');
EXEC dbo.a35_HistoryError N'R06 salary after retirement refused',@Sql,52118;
EXEC dbo.a_TiepNhanNhanVien N'R06 salary first','TEST-R06A',N'PT',10000000,1;
SELECT @MaNV=MaNV FROM dbo.NHAN_VIEN WHERE HoTen=N'R06 salary first';
EXEC dbo.a_LenLichLuong @MaNV,11000000,@Start;
SET @Sql=CONCAT(N'EXEC dbo.a_NghiViecNhanVien ',@MaNV,N';');
EXEC dbo.a35_HistoryError N'R06 pending salary blocks retirement without auto cancel',@Sql,52119;
SELECT @Salary=MaLSL FROM dbo.LICH_SU_LUONG WHERE MaNV=@MaNV AND NgayBatDau=@Start;
EXEC dbo.a_HuyLichLuong @MaNV,@Salary,N'Explicit cancellation before retirement';
EXEC dbo.a_NghiViecNhanVien @MaNV;
SELECT @Actual=CONCAT(COUNT(*),';',(SELECT COUNT(*) FROM dbo.A_LICH_SU_HUY WHERE Loai='Salary' AND MaLich=@Salary))
 FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV AND NgayKetThuc=@D;
EXEC dbo.a35_Assert N'R06 explicit salary cancel enables D+1 retirement',N'1;1',@Actual;
EXEC dbo.a_TiepNhanNhanVien N'R06 retirement first','TEST-R06B',N'PT',10000000,1;
SELECT @MaNV=MaNV FROM dbo.NHAN_VIEN WHERE HoTen=N'R06 retirement first';
EXEC dbo.a_NghiViecNhanVien @MaNV;
SET @Sql=CONCAT(N'DECLARE @Start DATE=DATEADD(day,5,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time''));EXEC dbo.a_LenLichLuong ',@MaNV,N',11000000,@Start;');
EXEC dbo.a35_HistoryError N'R06 retirement first blocks new future salary',@Sql,52118;
GO
