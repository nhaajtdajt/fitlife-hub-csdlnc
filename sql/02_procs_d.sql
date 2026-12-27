SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.d_ThanhToan
    @MaYeuCau uniqueidentifier, @MaNV int, @MaHV int, @GiamGia bigint,
    @HinhThuc nvarchar(20), @Gio nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @hash binary(32)=HASHBYTES('SHA2_256',CONCAT(@MaNV,'/',@MaHV,'/',@GiamGia,'/',@HinhThuc,'/',@Gio)),
            @hd bigint,@cu binary(32),@cn int,@luc datetime2(3),@tong bigint,@soSP int;
    DECLARE @dong TABLE(MaHM int PRIMARY KEY, SoLuong int NOT NULL CHECK(SoLuong>0),
                        DonGia bigint NOT NULL, SanPham bit);
    INSERT @dong(MaHM,SoLuong,DonGia)
    SELECT MaHM,SoLuong,DonGia FROM OPENJSON(@Gio) WITH(MaHM int,SoLuong int,DonGia bigint);
    IF NOT EXISTS(SELECT 1 FROM @dong) THROW 51003,N'Giỏ hàng trống',1;
    BEGIN TRAN;
    SELECT @hd=MaHD,@cu=DauVanTay FROM dbo.HOA_DON WITH(UPDLOCK,HOLDLOCK)
    WHERE MaYeuCau=@MaYeuCau;
    IF @hd IS NOT NULL
    BEGIN
        IF @cu<>@hash THROW 51004,N'Mã yêu cầu đã dùng cho đơn khác',1;
        COMMIT;
        SELECT @hd MaHD;
        RETURN;
    END;
    -- Giờ Việt Nam, không phụ thuộc múi giờ máy chủ.
    SET @luc=DATEADD(HOUR, 7, SYSUTCDATETIME());
    SELECT @cn=n.MaCNHienTai
    FROM dbo.NHAN_VIEN n WITH(HOLDLOCK) JOIN dbo.LICH_SU_CONG_TAC l WITH(HOLDLOCK)
        ON l.MaNV=n.MaNV AND l.MaCN=n.MaCNHienTai
    WHERE n.MaNV=@MaNV AND l.NgayBatDau<=CAST(@luc AS date)
      AND (l.NgayKetThuc IS NULL OR l.NgayKetThuc>=CAST(@luc AS date));
    IF @cn IS NULL THROW 51005,N'Nhân viên không có chi nhánh hợp lệ',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.HOI_VIEN WITH(UPDLOCK,HOLDLOCK) WHERE MaHV=@MaHV)
        THROW 51006,N'Hội viên không tồn tại',1;
    UPDATE d SET SanPham=IIF(h.LoaiHangMuc=N'Sản phẩm',1,0)
    FROM @dong d JOIN dbo.HANG_MUC_CUNG_CAP h WITH(HOLDLOCK)
        ON h.MaHM=d.MaHM AND h.Gia=d.DonGia AND h.DangKinhDoanh=1;
    IF EXISTS(SELECT 1 FROM @dong WHERE SanPham IS NULL)
        THROW 51007,N'Hàng mục ngừng bán hoặc giá đã đổi',1;
    SELECT @tong=SUM(SoLuong*DonGia),@soSP=SUM(CONVERT(int,SanPham)) FROM @dong;
    IF @GiamGia<0 OR @GiamGia>@tong THROW 51008,N'Giảm giá không hợp lệ',1;
    INSERT dbo.HOA_DON(MaHV,MaNV,MaCN,NgayLap,GiamGia,TongTien,HinhThucThanhToan,MaYeuCau,DauVanTay)
    VALUES(@MaHV,@MaNV,@cn,@luc,@GiamGia,@tong-@GiamGia,@HinhThuc,@MaYeuCau,@hash);
    SET @hd=SCOPE_IDENTITY();
    INSERT dbo.CHI_TIET_HOA_DON(MaHD,MaHM,SoLuong,DonGia) SELECT @hd,MaHM,SoLuong,DonGia FROM @dong;
    UPDATE k SET SoLuongTon=SoLuongTon-d.SoLuong
    FROM dbo.TON_KHO k JOIN @dong d ON k.MaHM=d.MaHM
    WHERE k.MaCN=@cn AND d.SanPham=1 AND k.SoLuongTon>=d.SoLuong;
    IF @@ROWCOUNT<>@soSP THROW 51009,N'Chưa mở bán hoặc không đủ tồn kho',1;
    DECLARE @ketQua int;
    EXEC @ketQua=dbo.sp_CapNhatDiemHang @MaHD=@hd;
    IF @ketQua<>0 THROW 51010,N'Không thể tạo gói hoặc cộng điểm',1;
    COMMIT;
    SELECT @hd MaHD;
END;
GO
CREATE OR ALTER PROCEDURE dbo.d_SanPham @MaHM int,@Ten nvarchar(150),@Gia bigint,@Ban bit AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(TRIM(@Ten),'') IS NULL OR @Gia<=0 THROW 51011,N'Tên hoặc giá không hợp lệ',1;
    IF @MaHM IS NULL
        INSERT dbo.HANG_MUC_CUNG_CAP(TenSanPham,LoaiHangMuc,Gia,DangKinhDoanh)
        VALUES(TRIM(@Ten),N'Sản phẩm',@Gia,@Ban);
    ELSE
    BEGIN
        UPDATE dbo.HANG_MUC_CUNG_CAP SET TenSanPham=TRIM(@Ten),Gia=@Gia,DangKinhDoanh=@Ban
        WHERE MaHM=@MaHM AND LoaiHangMuc=N'Sản phẩm';
        IF @@ROWCOUNT=0 THROW 51012,N'Không tìm thấy sản phẩm',1;
    END;
END;
GO
CREATE OR ALTER PROCEDURE dbo.d_Kho @MaCN int,@MaHM int,@TacVu varchar(10),@Luong int AS
BEGIN
    SET NOCOUNT ON;
    IF @TacVu='open'
        INSERT dbo.TON_KHO SELECT @MaCN,MaHM,@Luong FROM dbo.HANG_MUC_CUNG_CAP
        WHERE MaHM=@MaHM AND DangKinhDoanh=1 AND LoaiHangMuc=N'Sản phẩm' AND @Luong>=0;
    ELSE IF @TacVu='close'
        DELETE dbo.TON_KHO WHERE MaCN=@MaCN AND MaHM=@MaHM AND SoLuongTon=0;
    ELSE
        UPDATE dbo.TON_KHO SET SoLuongTon=SoLuongTon+@Luong
        WHERE MaCN=@MaCN AND MaHM=@MaHM AND @TacVu='adjust' AND SoLuongTon+@Luong>=0;
    IF @@ROWCOUNT=0 THROW 51013,N'Kiểm tra trạng thái mở bán và số lượng tồn',1;
END;
GO
GRANT EXECUTE ON dbo.d_Kho TO fitlife_d;
GRANT EXECUTE ON dbo.d_SanPham TO fitlife_d;
GRANT EXECUTE ON dbo.d_ThanhToan TO fitlife_d;
