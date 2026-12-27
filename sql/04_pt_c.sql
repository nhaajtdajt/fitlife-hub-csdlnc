CREATE OR ALTER PROCEDURE dbo.C_KhoaPT @MaNV int AS
BEGIN
    SET NOCOUNT ON;
    IF @@TRANCOUNT=0 OR @MaNV IS NULL THROW 51021,N'Cần giao dịch và mã PT',1;
    -- Chung tài nguyên và thứ tự lấy khóa với a_DieuChuyenPT.
    DECLARE @rc int,@resource nvarchar(255)=CONCAT(N'FitLife:PT:',CONVERT(nvarchar(11),@MaNV));
    EXEC @rc=sys.sp_getapplock @Resource=@resource,@LockMode='Exclusive',
         @LockOwner='Transaction',@LockTimeout=5000,@DbPrincipal='public';
    IF @rc<0 THROW 51021,N'Không lấy được khóa PT, vui lòng thử lại',1;
END;
GO
-- R15, R18. Không cộng trực tiếp 1 giờ vào time vì 23:00 sẽ quay về 00:00.
CREATE OR ALTER FUNCTION dbo.C_Khung(@MaCN int,@Ngay date)
RETURNS TABLE AS RETURN
SELECT n.MaNV,TIMEFROMPARTS(h.value,0,0,0,0) AS Gio
FROM dbo.NHAN_VIEN n JOIN dbo.LICH_SU_CONG_TAC s ON s.MaNV=n.MaNV
JOIN dbo.CHI_NHANH c ON c.MaCN=s.MaCN
CROSS JOIN GENERATE_SERIES(0,22) h
WHERE n.ChucVu=N'PT' AND c.MaCN=@MaCN AND s.NgayBatDau<=@Ngay
  AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@Ngay)
  AND TIMEFROMPARTS(h.value,0,0,0,0)>=c.GioMoCua
  AND TIMEFROMPARTS(h.value+1,0,0,0,0)<=c.GioDongCua;
GO
CREATE OR ALTER PROCEDURE dbo.C_LichTrong @MaCN int,@Ngay date,@MaNV int=NULL AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t datetime2(3)=dbo.C_Now();
    SELECT k.MaNV,k.Gio FROM dbo.C_Khung(@MaCN,@Ngay) k
    WHERE (@MaNV IS NULL OR k.MaNV=@MaNV)
        AND DATEADD(hour,DATEPART(hour,k.Gio),CAST(@Ngay AS datetime2))>@t
        AND NOT EXISTS (SELECT 1 FROM dbo.LICH_HEN_PT l WHERE l.MaNV=k.MaNV
            AND l.NgayTap=@Ngay AND l.ThoiGianBatDau=k.Gio AND l.TrangThai<>1)
    ORDER BY k.MaNV,k.Gio OPTION(RECOMPILE);
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_Dat @MaHV int,@MaNV int,@MaCN int,@Ngay date,@Gio time AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        EXEC dbo.C_KhoaPT @MaNV;
        IF NOT EXISTS (SELECT 1 FROM dbo.NHAN_VIEN WITH(UPDLOCK,HOLDLOCK) WHERE MaNV=@MaNV)
            THROW 51010,N'Không có PT',1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HOI_VIEN WITH(UPDLOCK,HOLDLOCK) WHERE MaHV=@MaHV)
            THROW 51011,N'Không có hội viên',1;
        IF NOT EXISTS (SELECT 1 FROM dbo.C_Khung(@MaCN,@Ngay) WHERE MaNV=@MaNV AND Gio=@Gio)
            THROW 51012,N'Sai giờ, chi nhánh hoặc công tác PT',1;
        IF EXISTS (SELECT 1 FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=l.MaGHV
            WHERE g.MaHV=@MaHV AND l.NgayTap=@Ngay AND l.ThoiGianBatDau=@Gio AND l.TrangThai<>1)
            THROW 51013,N'Hội viên đã có lịch cùng giờ',1;
        DECLARE @goi int;
        SELECT TOP(1) @goi=g.MaGHV
        FROM dbo.GOI_HOI_VIEN g WITH(UPDLOCK) JOIN dbo.HANG_MUC_CUNG_CAP m ON m.MaHM=g.MaHM
        WHERE g.MaHV=@MaHV AND m.LoaiHangMuc=N'PT' AND @Ngay BETWEEN g.NgayKichHoat AND g.NgayHetHan
            AND g.SoBuoiConLai>(SELECT COUNT(*) FROM dbo.LICH_HEN_PT l WHERE l.MaGHV=g.MaGHV AND l.TrangThai=0)
        ORDER BY g.NgayHetHan,g.MaGHV;
        IF @goi IS NULL THROW 51014,N'Không còn buổi PT phù hợp',1;
        IF DATEADD(hour,DATEPART(hour,@Gio),CAST(@Ngay AS datetime2))<=dbo.C_Now()
            THROW 51015,N'Giờ tập phải ở tương lai',1;
        INSERT dbo.LICH_HEN_PT(MaGHV,MaNV,MaCN,NgayTap,ThoiGianBatDau)
        VALUES(@goi,@MaNV,@MaCN,@Ngay,@Gio);
        COMMIT;
        SELECT CAST(SCOPE_IDENTITY() AS bigint) AS MaLH,@goi AS MaGHV;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        IF ERROR_NUMBER() IN (2601,2627) THROW 51016,N'PT đã có lịch, hãy chọn khung khác',1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_Huy @MaHV int,@MaLH bigint AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @pt int=(SELECT MaNV FROM dbo.LICH_HEN_PT WHERE MaLH=@MaLH);
    IF @pt IS NULL THROW 51017,N'Không có lịch',1;
    BEGIN TRAN;
    EXEC dbo.C_KhoaPT @pt;
    UPDATE l SET TrangThai=1 FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=l.MaGHV
    WHERE l.MaLH=@MaLH AND l.MaNV=@pt AND g.MaHV=@MaHV AND l.TrangThai=0
      AND DATEADD(hour,DATEPART(hour,l.ThoiGianBatDau)-2,CAST(l.NgayTap AS datetime2))>=dbo.C_Now();
    IF @@ROWCOUNT<>1 THROW 51017,N'Sai chủ lịch, trạng thái hoặc còn dưới 2 giờ',1;
    COMMIT;
END;
GO
-- Chốt danh sách lịch đến hạn một lần rồi xử lý từng lịch trong giao dịch riêng, nên luôn dừng.
-- Lịch lỗi được hoàn tác, bỏ qua và đếm vào SoLichLoi, không chặn lịch của người khác; lần chạy sau thử lại.
-- Lấy khóa PT rồi khóa gói trước khi cập nhật lịch.
CREATE OR ALTER PROCEDURE dbo.C_HoanThanh AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT<>0 THROW 51018,N'Phải chạy ngoài giao dịch',1;
    DECLARE @t datetime2(3)=dbo.C_Now(),@i int=1,@lh bigint,@goi int,@n int=0,@loi int=0,@k int,@pt int;
    DECLARE @den TABLE(i int IDENTITY PRIMARY KEY,MaLH bigint,MaGHV int,MaNV int);
    INSERT @den(MaLH,MaGHV,MaNV) SELECT MaLH,MaGHV,MaNV FROM dbo.LICH_HEN_PT
    WHERE TrangThai=0 AND NgayTap>=DATETRUNC(month,CAST(@t AS date))
      AND (NgayTap<CAST(@t AS date) OR (NgayTap=CAST(@t AS date) AND ThoiGianBatDau<=CAST(@t AS time)))
    ORDER BY NgayTap,ThoiGianBatDau,MaLH;
    WHILE 1=1
    BEGIN
        SELECT @lh=MaLH,@goi=MaGHV,@pt=MaNV FROM @den WHERE i=@i;
        IF @@ROWCOUNT=0 BREAK;
        SET @i+=1;
        BEGIN TRY
            BEGIN TRAN;
            EXEC dbo.C_KhoaPT @pt;
            SELECT @k=SoBuoiConLai FROM dbo.GOI_HOI_VIEN WITH(UPDLOCK) WHERE MaGHV=@goi;
            -- Không còn khớp nghĩa là vừa bị hủy, hoặc đã sang tháng mới (R21): để nguyên.
            UPDATE dbo.LICH_HEN_PT SET TrangThai=2 WHERE MaLH=@lh AND MaNV=@pt AND MaGHV=@goi AND TrangThai=0
              AND NgayTap>=DATETRUNC(month,CAST(dbo.C_Now() AS date));
            IF @@ROWCOUNT=1
            BEGIN
                UPDATE dbo.GOI_HOI_VIEN SET SoBuoiConLai=SoBuoiConLai-1 WHERE MaGHV=@goi AND SoBuoiConLai>0;
                IF @@ROWCOUNT<>1 THROW 51018,N'Số buổi không khớp lịch',1;
                COMMIT;
                SET @n+=1;
            END
            ELSE COMMIT;
        END TRY
        BEGIN CATCH
            IF XACT_STATE()<>0 ROLLBACK;
            SET @loi+=1;
        END CATCH;
    END;
    SELECT @n AS SoLichHoanThanh,
        (SELECT COUNT(*) FROM dbo.LICH_HEN_PT WHERE TrangThai=0 AND NgayTap<DATETRUNC(month,CAST(dbo.C_Now() AS date))) AS CanDoiSoatThangCu,
        @loi AS SoLichLoi;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_DanhGia @MaHV int,@MaLH bigint,@Diem int,@NhanXet nvarchar(1000)=NULL AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.DANH_GIA_HLV(MaLH,Diem,NhanXet)
    SELECT l.MaLH,@Diem,@NhanXet FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=l.MaGHV
    WHERE l.MaLH=@MaLH AND l.TrangThai=2 AND g.MaHV=@MaHV;
    IF @@ROWCOUNT<>1 THROW 51019,N'Lịch chưa hoàn thành hoặc sai hội viên',1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_LichSu @Tu date,@Den date,@MaHV int=NULL,@MaNV int=NULL AS
BEGIN
    SET NOCOUNT ON;
    IF @MaHV IS NULL AND @MaNV IS NULL THROW 51020,N'Cần mã hội viên hoặc PT',1;
    IF @MaHV IS NOT NULL
        SELECT c.* FROM dbo.CHECK_IN c JOIN dbo.GOI_HOI_VIEN g ON c.MaGHV=g.MaGHV
        WHERE g.MaHV=@MaHV AND c.ThoiGianVao>=@Tu AND c.ThoiGianVao<DATEADD(day,1,@Den)
        ORDER BY c.ThoiGianVao DESC;
    SELECT l.*,g.MaHV FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=l.MaGHV
    WHERE l.NgayTap BETWEEN @Tu AND @Den AND (@MaHV IS NULL OR g.MaHV=@MaHV)
        AND (@MaNV IS NULL OR l.MaNV=@MaNV) ORDER BY l.NgayTap,l.ThoiGianBatDau;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_HieuSuat @MaCN int,@Tu date,@Den date,@MaNV int=NULL AS
BEGIN
    SET NOCOUNT ON;
    SELECT l.MaNV,COUNT(*) AS SoBuoi,COUNT(d.MaDG) AS SoDanhGia,AVG(CAST(d.Diem AS decimal(5,2))) AS DiemTB
    FROM dbo.LICH_HEN_PT l LEFT JOIN dbo.DANH_GIA_HLV d ON d.MaLH=l.MaLH
    WHERE l.MaCN=@MaCN AND l.TrangThai=2 AND l.NgayTap BETWEEN @Tu AND @Den
        AND (@MaNV IS NULL OR l.MaNV=@MaNV) GROUP BY l.MaNV;
END;
GO
