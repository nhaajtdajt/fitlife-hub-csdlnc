-- Nâng cấp web trên DB đã cài đặt. Không sửa thủ tục gốc, dữ liệu hay chỉ mục.
-- Latin1_General_100_CI_AI cho phép tìm "Nguyen" và "Dang" với tên Nguyễn và Đặng. CHARINDEX tìm theo nghĩa đen.
-- @skip và @take được tính từ page và pageSize đã kiểm tra tại API.
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.d_HoaDonTrang
    @skip bigint, @take int, @q nvarchar(100)=NULL,
    @MaHD bigint=NULL, @MaHV int=NULL, @MaNV int=NULL, @MaCN int=NULL,
    @Tu date=NULL, @Den date=NULL, @HinhThuc nvarchar(20)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @Tu>@Den THROW 51514,N'Khoảng ngày không hợp lệ',1;
    -- Chỉ giữ khóa để đếm và chọn trang, không sao chép toàn bộ hóa đơn.
    CREATE TABLE #ids (MaHD bigint PRIMARY KEY);
    INSERT #ids SELECT MaHD FROM dbo.HOA_DON
    WHERE (@MaHD IS NULL OR MaHD=@MaHD) AND (@MaHV IS NULL OR MaHV=@MaHV)
      AND (@MaNV IS NULL OR MaNV=@MaNV) AND (@MaCN IS NULL OR MaCN=@MaCN)
      AND (@Tu IS NULL OR NgayLap>=@Tu) AND (@Den IS NULL OR NgayLap<DATEADD(day,1,@Den))
      AND (@HinhThuc IS NULL OR HinhThucThanhToan=@HinhThuc)
      AND (@q IS NULL OR MaHD=TRY_CONVERT(bigint,@q) OR MaHV=TRY_CONVERT(int,@q)
           OR MaNV=TRY_CONVERT(int,@q))
    OPTION(RECOMPILE);
    DECLARE @total int=@@ROWCOUNT;
    SELECT h.MaHD,h.MaCN,h.MaNV,h.MaHV,CONVERT(varchar(19),h.NgayLap,120) NgayLap,
           h.GiamGia,h.TongTien,h.HinhThucThanhToan
    FROM (SELECT MaHD FROM #ids ORDER BY MaHD DESC OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY) i
    JOIN dbo.HOA_DON h ON h.MaHD=i.MaHD ORDER BY h.MaHD DESC;
    SELECT @total AS total;
END;
GO
CREATE OR ALTER PROCEDURE dbo.a_NhanVienTrang
    @skip bigint, @take int, @q nvarchar(100)=NULL,
    @MaCN int=NULL, @ChucVu nvarchar(30)=NULL, @GomDaNghi bit=0
AS
BEGIN
    SET NOCOUNT ON;
    SELECT n.MaNV,n.HoTen,RTRIM(n.SDT) SDT,n.ChucVu,n.MaCNHienTai,c.TenCN,n.LuongCoBan
    INTO #nv FROM dbo.NHAN_VIEN n LEFT JOIN dbo.CHI_NHANH c ON c.MaCN=n.MaCNHienTai
    WHERE (@MaCN IS NULL OR n.MaCNHienTai=@MaCN) AND (@ChucVu IS NULL OR n.ChucVu=@ChucVu)
      AND (n.MaCNHienTai IS NOT NULL OR (@GomDaNghi=1 AND @MaCN IS NULL))
      AND (@q IS NULL OR n.MaNV=TRY_CONVERT(int,@q) OR CHARINDEX(@q,n.HoTen COLLATE Latin1_General_100_CI_AI)>0);
    DECLARE @total int=@@ROWCOUNT;
    SELECT * FROM #nv ORDER BY MaNV OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY;
    SELECT @total AS total;
END;
GO
CREATE OR ALTER PROCEDURE dbo.d_DanhMucTrang
    @skip bigint, @take int, @q nvarchar(100)=NULL,
    @MaCN int=NULL, @Loai nvarchar(30)=NULL, @DangKinhDoanh bit=NULL, @HetHang bit=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT h.MaHM,h.TenSanPham,h.LoaiHangMuc,h.Gia,h.DangKinhDoanh,k.MaCN,k.SoLuongTon
    INTO #dm FROM dbo.HANG_MUC_CUNG_CAP h
    LEFT JOIN dbo.TON_KHO k ON k.MaHM=h.MaHM AND k.MaCN=@MaCN
    WHERE (@MaCN IS NULL OR k.MaCN IS NOT NULL) AND (@Loai IS NULL OR h.LoaiHangMuc=@Loai)
      AND (@DangKinhDoanh IS NULL OR h.DangKinhDoanh=@DangKinhDoanh)
      AND (@HetHang IS NULL OR (@HetHang=1 AND k.SoLuongTon=0) OR (@HetHang=0 AND k.SoLuongTon>0))
      AND (@q IS NULL OR h.MaHM=TRY_CONVERT(int,@q) OR CHARINDEX(@q,h.TenSanPham COLLATE Latin1_General_100_CI_AI)>0);
    DECLARE @total int=@@ROWCOUNT;
    SELECT * FROM #dm ORDER BY SoLuongTon,MaHM OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY;
    SELECT @total AS total;
    -- Ô mở bán cần danh sách độc lập với bộ lọc và trang tồn kho.
    IF @MaCN IS NOT NULL
        SELECT MaHM,TenSanPham FROM dbo.HANG_MUC_CUNG_CAP h
        WHERE LoaiHangMuc=N'Sản phẩm' AND DangKinhDoanh=1
          AND NOT EXISTS (SELECT 1 FROM dbo.TON_KHO k WHERE k.MaCN=@MaCN AND k.MaHM=h.MaHM)
        ORDER BY MaHM;
END;
GO
CREATE OR ALTER PROCEDURE dbo.b_ChamSocTrang
    @skip bigint, @take int, @MaCN int, @SapHetHan bit,
    @q nvarchar(100)=NULL, @SoNgay int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Dùng lại chính quy tắc hạn gói và lần đến gần nhất của module B.
    CREATE TABLE #hv (MaHV int, HoTen nvarchar(100), SDT char(10), NgayHetHan date);
    IF @SapHetHan=1
    BEGIN
        SET @SoNgay=ISNULL(@SoNgay,7);
        INSERT #hv EXEC dbo.b_SapHetHan @MaCN,@SoNgay;
    END
    ELSE
    BEGIN
        SET @SoNgay=ISNULL(@SoNgay,30);
        INSERT #hv (MaHV,HoTen,SDT) EXEC dbo.b_LauChuaQuayLai @MaCN,@SoNgay;
    END;
    IF @q IS NOT NULL
        DELETE FROM #hv WHERE MaHV<>ISNULL(TRY_CONVERT(int,@q),-1)
          AND CHARINDEX(@q,HoTen COLLATE Latin1_General_100_CI_AI)=0;
    SELECT * FROM #hv ORDER BY NgayHetHan,MaHV OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY;
    SELECT COUNT(*) AS total FROM #hv;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_HienDienTrang
    @skip bigint, @take int, @MaCN int, @q nvarchar(100)=NULL, @ThietBi nvarchar(100)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    CREATE TABLE #phien (MaCI bigint, MaHV int, ThoiGianVao datetime2(3), SucChua int,
                         SoPhien bigint, HoTen nvarchar(100), MaGHV int, ThietBiVao nvarchar(100));
    INSERT #phien EXEC dbo.C_HienDien @MaCN;
    DECLARE @present int=@@ROWCOUNT;
    DELETE FROM #phien WHERE (@ThietBi IS NOT NULL AND ThietBiVao<>@ThietBi)
       OR (@q IS NOT NULL AND MaHV<>ISNULL(TRY_CONVERT(int,@q),-1) AND MaGHV<>ISNULL(TRY_CONVERT(int,@q),-1)
           AND CHARINDEX(@q,HoTen COLLATE Latin1_General_100_CI_AI)=0);
    SELECT * FROM #phien ORDER BY ThoiGianVao DESC,MaCI DESC OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY;
    SELECT COUNT(*) AS total,@present AS present FROM #phien;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_LichSuTrang
    @skip bigint, @take int, @Tu date, @Den date, @MaHV int=NULL, @MaNV int=NULL,
    @q nvarchar(100)=NULL, @Loai varchar(3)='PT', @TrangThai tinyint=NULL, @MaCN int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @MaHV IS NULL AND @MaNV IS NULL THROW 51020,N'Cần mã hội viên hoặc PT',1;
    IF @Tu>@Den THROW 51514,N'Khoảng ngày không hợp lệ',1;
    DECLARE @total int;
    IF @Loai='Vao'
    BEGIN
        SELECT c.* INTO #vao FROM dbo.CHECK_IN c JOIN dbo.GOI_HOI_VIEN g ON c.MaGHV=g.MaGHV
        WHERE g.MaHV=@MaHV AND c.ThoiGianVao>=@Tu AND c.ThoiGianVao<DATEADD(day,1,@Den)
          AND (@MaCN IS NULL OR c.MaCN=@MaCN)
          AND (@q IS NULL OR c.MaCI=TRY_CONVERT(bigint,@q) OR c.MaGHV=TRY_CONVERT(int,@q)
               OR CHARINDEX(@q,c.ThietBiVao COLLATE Latin1_General_100_CI_AI)>0);
        SET @total=@@ROWCOUNT;
        SELECT * FROM #vao ORDER BY ThoiGianVao DESC,MaCI DESC OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY;
    END
    ELSE
    BEGIN
        SELECT l.*,g.MaHV,n.HoTen AS TenPT INTO #lich
        FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=l.MaGHV
        JOIN dbo.NHAN_VIEN n ON n.MaNV=l.MaNV
        WHERE l.NgayTap BETWEEN @Tu AND @Den AND (@MaHV IS NULL OR g.MaHV=@MaHV)
          AND (@MaNV IS NULL OR l.MaNV=@MaNV) AND (@MaCN IS NULL OR l.MaCN=@MaCN)
          AND (@TrangThai IS NULL OR l.TrangThai=@TrangThai)
          AND (@q IS NULL OR l.MaLH=TRY_CONVERT(bigint,@q) OR l.MaNV=TRY_CONVERT(int,@q)
               OR CHARINDEX(@q,n.HoTen COLLATE Latin1_General_100_CI_AI)>0);
        SET @total=@@ROWCOUNT;
        SELECT * FROM #lich ORDER BY NgayTap DESC,ThoiGianBatDau DESC,MaLH DESC
        OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY;
    END;
    SELECT @total AS total;
END;
GO
GRANT EXECUTE ON dbo.a_NhanVienTrang TO a_personnel_operator;
GRANT EXECUTE ON dbo.b_ChamSocTrang TO fitlife_b;
GRANT EXECUTE ON dbo.C_HienDienTrang TO C_Operator;
GRANT EXECUTE ON dbo.C_LichSuTrang TO C_Operator;
GRANT EXECUTE ON dbo.d_DanhMucTrang TO fitlife_d;
GRANT EXECUTE ON dbo.d_HoaDonTrang TO fitlife_d;
GO
