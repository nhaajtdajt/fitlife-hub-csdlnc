SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.d_DanhMuc AS
BEGIN
    SET NOCOUNT ON;
    SELECT MaHM,TenSanPham,LoaiHangMuc,Gia,DangKinhDoanh FROM dbo.HANG_MUC_CUNG_CAP ORDER BY MaHM;
    SELECT k.MaCN,k.MaHM,h.TenSanPham,k.SoLuongTon FROM dbo.TON_KHO k
    JOIN dbo.HANG_MUC_CUNG_CAP h ON k.MaHM=h.MaHM ORDER BY k.MaCN,k.MaHM;
    SELECT MaCN,SucChua FROM dbo.CHI_NHANH ORDER BY MaCN;
END;
GO
CREATE OR ALTER PROCEDURE dbo.d_HoaDon @MaHD bigint=NULL,@MaHV int=NULL,@MaNV int=NULL,
    @MaCN int=NULL,@Tu date=NULL,@Den date=NULL AS
BEGIN
    SET NOCOUNT ON;
    IF @Tu>@Den THROW 51514,N'Khoảng ngày không hợp lệ',1;
    SELECT TOP(100) MaHD,MaCN,MaNV,MaHV,CONVERT(varchar(19),NgayLap,120) NgayLap,
        GiamGia,TongTien,HinhThucThanhToan
    FROM dbo.HOA_DON WHERE (@MaHD IS NULL OR MaHD=@MaHD) AND (@MaHV IS NULL OR MaHV=@MaHV)
      AND (@MaNV IS NULL OR MaNV=@MaNV) AND (@MaCN IS NULL OR MaCN=@MaCN)
      AND (@Tu IS NULL OR NgayLap>=@Tu) AND (@Den IS NULL OR NgayLap<DATEADD(day,1,@Den))
    ORDER BY MaHD DESC OPTION(RECOMPILE);
    IF @MaHD IS NOT NULL
        SELECT d.MaHM,h.TenSanPham,d.SoLuong,d.DonGia,d.SoLuong*d.DonGia ThanhTien
        FROM dbo.CHI_TIET_HOA_DON d JOIN dbo.HANG_MUC_CUNG_CAP h ON d.MaHM=h.MaHM
        WHERE d.MaHD=@MaHD;
END;
GO
CREATE OR ALTER PROCEDURE dbo.d_DoanhThu @Tu date,@Den date,@MaCN int=NULL,@Loai nvarchar(30)=NULL AS
BEGIN
    SET NOCOUNT ON;
    IF @Tu>@Den THROW 51514,N'Khoảng ngày không hợp lệ',1;
    SELECT MaCN,SUM(ThucThu) ThucThu,SUM(SoDon) SoDon
    FROM dbo.d_TheoNgay WITH(NOEXPAND)
    WHERE Ngay>=@Tu AND Ngay<=@Den AND (@MaCN IS NULL OR MaCN=@MaCN)
    GROUP BY MaCN OPTION(RECOMPILE);
    SELECT h.MaCN,d.MaHM,m.TenSanPham,SUM(CONVERT(bigint,d.SoLuong)) DaBan,
           SUM(d.SoLuong*d.DonGia) TruocGiam
    FROM dbo.HOA_DON h JOIN dbo.CHI_TIET_HOA_DON d ON h.MaHD=d.MaHD
    JOIN dbo.HANG_MUC_CUNG_CAP m ON m.MaHM=d.MaHM
    WHERE h.NgayLap>=@Tu AND h.NgayLap<DATEADD(day,1,@Den)
      AND (@MaCN IS NULL OR h.MaCN=@MaCN) AND (@Loai IS NULL OR @Loai=m.LoaiHangMuc)
    GROUP BY h.MaCN,d.MaHM,m.TenSanPham ORDER BY DaBan DESC OPTION(RECOMPILE);
END;
GO
-- QT-D6: doanh thu thực thu theo ngày, tháng, quý hoặc năm. Ky trả về ngày đầu kỳ.
CREATE OR ALTER PROCEDURE dbo.d_DoanhThuTheoKy @Tu date,@Den date,@Ky varchar(10),@MaCN int=NULL AS
BEGIN
    SET NOCOUNT ON;
    IF @Tu>@Den OR ISNULL(@Ky,'') NOT IN('ngay','thang','quy','nam') THROW 51514,N'Khoảng ngày hoặc kỳ không hợp lệ',1;
    SELECT k.Ky,t.MaCN,SUM(t.ThucThu) ThucThu,SUM(t.SoDon) SoDon
    FROM dbo.d_TheoNgay t WITH(NOEXPAND)
    CROSS APPLY(SELECT CASE @Ky WHEN 'ngay' THEN t.Ngay WHEN 'thang' THEN DATETRUNC(month,t.Ngay)
                       WHEN 'quy' THEN DATETRUNC(quarter,t.Ngay) ELSE DATETRUNC(year,t.Ngay) END) k(Ky)
    WHERE t.Ngay>=@Tu AND t.Ngay<=@Den AND (@MaCN IS NULL OR t.MaCN=@MaCN)
    GROUP BY k.Ky,t.MaCN ORDER BY k.Ky,t.MaCN OPTION(RECOMPILE);
END;
GO
CREATE OR ALTER PROCEDURE dbo.d_LapDay @Ngay date,@MaCN int=NULL AS
BEGIN
    SET NOCOUNT ON;
    WITH Moc AS (
        SELECT MaCN,SucChua,DATEADD(hour,value,CONVERT(datetime2,@Ngay)) T
        FROM dbo.CHI_NHANH CROSS JOIN GENERATE_SERIES(0,23)
        WHERE @MaCN IS NULL OR MaCN=@MaCN
    )
    SELECT m.MaCN,DATEPART(hour,T) Gio,COUNT(c.MaCN) SoNguoi,m.SucChua,
           CAST(100.0*COUNT_BIG(c.MaCN)/m.SucChua AS decimal(15,2)) TyLe
    FROM Moc m LEFT JOIN dbo.CHECK_IN c ON c.MaCN=m.MaCN AND c.ThoiGianVao<=T
      -- Job cuối ngày đóng mọi phiên (quyết định 22) nên không phiên nào dài quá 1 ngày; nhờ vậy không phải đọc cả lịch sử.
      AND c.ThoiGianVao>DATEADD(day,-1,T)
      AND (c.ThoiGianRa IS NULL OR c.ThoiGianRa>T)
    GROUP BY m.MaCN,m.SucChua,T ORDER BY m.MaCN,T OPTION(RECOMPILE);
END;
GO
GRANT EXECUTE ON dbo.d_HoaDon TO fitlife_d;
GRANT EXECUTE ON dbo.d_DoanhThu TO fitlife_d;
GRANT EXECUTE ON dbo.d_DoanhThuTheoKy TO fitlife_d;
GRANT EXECUTE ON dbo.d_LapDay TO fitlife_d;
GRANT EXECUTE ON dbo.d_DanhMuc TO fitlife_d;
