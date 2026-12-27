-- Chỉ chạy trên DB thử sau team_seed.sql. Ghi một hóa đơn, một phiên và một lịch hủy.
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
IF DB_NAME() NOT LIKE 'FitLife[_]A59[_]%' THROW 51800,N'Cần DB thử',1;
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo'))<>13
    OR (SELECT COUNT(*) FROM dbo.CHECK_IN)<70100
    OR (SELECT COUNT(*) FROM dbo.LICH_HEN_PT)<70000
    OR (SELECT COUNT(*) FROM dbo.DANH_GIA_HLV)<70000 THROW 51801,N'Thiếu dữ liệu',1;
DECLARE @id uniqueidentifier=NEWID(),@pt int,@cn int,@dest int,@hv int,
    @today date=dbo.C_Now(),@tomorrow date=DATEADD(day,1,CAST(dbo.C_Now() AS date));
SELECT TOP(1) @pt=n.MaNV,@cn=s.MaCN FROM dbo.NHAN_VIEN n JOIN dbo.LICH_SU_CONG_TAC s ON n.MaNV=s.MaNV
WHERE n.ChucVu=N'PT' AND s.NgayKetThuc IS NULL AND s.NgayBatDau<@today AND n.MaCNHienTai=s.MaCN ORDER BY n.MaNV;
SET @dest=1+@cn%12;
SELECT TOP(1) @hv=MaHV FROM dbo.HOI_VIEN h WHERE NOT EXISTS(SELECT 1 FROM dbo.GOI_HOI_VIEN g WHERE g.MaHV=h.MaHV) ORDER BY MaHV;
EXEC dbo.d_ThanhToan @id,@pt,@hv,0,N'Thẻ',
 N'[{"MaHM":1,"SoLuong":1,"DonGia":600000},{"MaHM":9,"SoLuong":1,"DonGia":4800000}]';
DECLARE @gym int=(SELECT MaGHV FROM dbo.GOI_HOI_VIEN WHERE MaHV=@hv AND MaHM=1),
        @goi int=(SELECT MaGHV FROM dbo.GOI_HOI_VIEN WHERE MaHV=@hv AND MaHM=9);
DECLARE @qr nvarchar(max)=CONCAT('[',@gym,',',@goi,']');
DECLARE @result table(q varchar(8000));
INSERT @result EXEC dbo.C_TraCongNhanh @qr;
IF NOT EXISTS(SELECT 1 FROM @result WHERE q='10') THROW 51802,N'Sai quyền gói vừa mua',1;
-- Mở cửa cả ngày trong lúc thử để chạy được vào mọi giờ, rồi trả lại giờ cũ.
DECLARE @mo time(0),@dong time(0);
SELECT @mo=GioMoCua,@dong=GioDongCua FROM dbo.CHI_NHANH WHERE MaCN=@cn;
UPDATE dbo.CHI_NHANH SET GioMoCua='00:00',GioDongCua='23:59:59' WHERE MaCN=@cn;
EXEC dbo.C_Vao @gym,@cn,N'Team';
UPDATE dbo.CHI_NHANH SET GioMoCua=@mo,GioDongCua=@dong WHERE MaCN=@cn;
EXEC dbo.C_Dat @hv,@pt,@cn,@tomorrow,'10:00';
DECLARE @lh bigint=(SELECT MaLH FROM dbo.LICH_HEN_PT WHERE MaGHV=@goi AND TrangThai=0);
IF @lh IS NULL THROW 51803,N'Thiếu lịch',1;
BEGIN TRY
    EXEC dbo.a_DieuChuyenPT @pt,@dest;
    THROW 51804,N'Điều chuyển khi vướng lịch',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>51208 THROW;
END CATCH;
EXEC dbo.C_Huy @hv,@lh;
DECLARE @hours table(cn int,h int,n int,cap int,p decimal(15,2));
INSERT @hours EXEC dbo.d_LapDay @today,@cn;
IF (SELECT COUNT(*) FROM @hours)<>24 OR EXISTS(
    SELECT 1 FROM @hours h WHERE h.n<>(SELECT COUNT(*) FROM dbo.CHECK_IN c
    WHERE c.MaCN=@cn AND c.ThoiGianVao<=DATEADD(hour,h.h,CAST(@today AS datetime2))
    AND (c.ThoiGianRa IS NULL OR c.ThoiGianRa>DATEADD(hour,h.h,CAST(@today AS datetime2)))))
    THROW 51805,N'Sai lấp đầy',1;
EXEC dbo.C_Ra @gym,N'Team';
DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS;
PRINT 'PASS A/B/C/D: 13 tables, payment, gate, PT conflict, cancellation, 24 occupancy counts';
