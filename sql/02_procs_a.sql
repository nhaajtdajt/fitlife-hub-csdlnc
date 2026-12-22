SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.a_TinhHoaHong
 @Nam INT, @Thang INT, @MaNV INT=NULL, @MaCN INT=NULL
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @@TRANCOUNT<>0 THROW 51100,N'Call in an independent transaction.',1;
 IF @Nam NOT BETWEEN 1 AND 9998 OR @Thang NOT BETWEEN 1 AND 12 OR @Nam IS NULL OR @Thang IS NULL
  THROW 51101,N'Invalid period.',1;
 DECLARE @TuNgay DATE=DATEFROMPARTS(@Nam,@Thang,1), @DenNgay DATE,
 @ThoiDiem DATETIME2(0), @Pending BIGINT;
 SET @DenNgay=DATEADD(month,1,@TuNgay);
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRY
  BEGIN TRANSACTION;
  SET @ThoiDiem=CONVERT(DATETIME2(0),SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
  IF @MaCN IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.CHI_NHANH WHERE MaCN=@MaCN)
   THROW 51102,N'Unknown branch.',1;
;WITH Nguon AS
(
    SELECT l.MaLH, l.MaNV, l.MaCN, l.NgayTap, l.ThoiGianBatDau,
           n.HoTen, n.ChucVu, n.MaNV AS MaNVTimThay,
           cn.TenCN, cn.MaCN AS MaCNTimThay,
           g.SoGiaiDoan, g.MaCNCongTac,
           h.SoKhoangMuc, h.MucHoaHongMoiBuoi
    FROM dbo.LICH_HEN_PT AS l
    LEFT JOIN dbo.NHAN_VIEN AS n ON n.MaNV = l.MaNV
    LEFT JOIN dbo.CHI_NHANH AS cn ON cn.MaCN = l.MaCN
    OUTER APPLY
    (
        SELECT COUNT_BIG(*) AS SoGiaiDoan, MIN(s.MaCN) AS MaCNCongTac
        FROM dbo.LICH_SU_CONG_TAC AS s
        WHERE s.MaNV = l.MaNV
          AND s.NgayBatDau <= l.NgayTap
          AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc >= l.NgayTap)
    ) AS g
    OUTER APPLY
    (
        SELECT COUNT_BIG(*) AS SoKhoangMuc,
               MIN(hh.MucHoaHongMoiBuoi) AS MucHoaHongMoiBuoi
        FROM dbo.HOA_HONG_CHI_NHANH AS hh
        WHERE g.SoGiaiDoan = 1
          AND hh.MaCN = g.MaCNCongTac
          AND hh.NgayBatDau <= l.NgayTap
          AND (hh.NgayKetThuc IS NULL OR hh.NgayKetThuc >= l.NgayTap)
    ) AS h
    WHERE l.TrangThai = 2
      AND l.NgayTap >= @TuNgay AND l.NgayTap < @DenNgay
      AND (@MaNV IS NULL OR l.MaNV = @MaNV)
      AND (@MaCN IS NULL OR l.MaCN = @MaCN)
), DanhGia AS
(
    SELECT *,
           CASE
             WHEN MaNVTimThay IS NULL THEN N'Thiếu nhân viên'
             WHEN ChucVu <> N'PT' THEN N'Nhân viên không phải PT'
             WHEN MaCNTimThay IS NULL THEN N'Thiếu chi nhánh của lịch'
             WHEN SoGiaiDoan = 0 THEN N'Thiếu giai đoạn công tác'
             WHEN SoGiaiDoan > 1 THEN N'Chồng giai đoạn công tác'
             WHEN MaCNCongTac <> MaCN THEN N'Sai chi nhánh'
             WHEN SoKhoangMuc = 0 THEN N'Thiếu mức hoa hồng'
             WHEN SoKhoangMuc > 1 THEN N'Chồng khoảng mức hoa hồng'
             ELSE NULL
           END AS LyDoBatThuong
    FROM Nguon
), PhanLoai AS
(
    SELECT *,
           CASE WHEN LyDoBatThuong IS NULL
                THEN CONVERT(DECIMAL(38,0), MucHoaHongMoiBuoi)
                ELSE NULL END AS TienHopLe
    FROM DanhGia
)
SELECT * INTO #PhanLoai FROM PhanLoai;
 SELECT @Pending=COUNT_BIG(*) FROM dbo.LICH_HEN_PT
 WHERE TrangThai=0 AND NgayTap>=@TuNgay AND NgayTap<@DenNgay
 AND (@MaNV IS NULL OR MaNV=@MaNV) AND (@MaCN IS NULL OR MaCN=@MaCN)
 AND (NgayTap<CONVERT(DATE,@ThoiDiem) OR (NgayTap=CONVERT(DATE,@ThoiDiem)
 AND ThoiGianBatDau<=CONVERT(TIME(0),@ThoiDiem)));
 COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
 SELECT @ThoiDiem AS ThoiDiemBaoCao, COUNT_BIG(*) AS SoBuoi,
 SUM(CONVERT(BIGINT,CASE WHEN LyDoBatThuong IS NOT NULL THEN 1 ELSE 0 END)) AS SoBatThuong,
 CONVERT(BIT,CASE WHEN EXISTS(SELECT 1 FROM #PhanLoai WHERE LyDoBatThuong IS NOT NULL) THEN 1 ELSE 0 END) AS ChuaDayDu,
 CONVERT(BIT,CASE WHEN CONVERT(DATE,@ThoiDiem)<@DenNgay OR @Pending>0 THEN 1 ELSE 0 END) AS TamTinh,
 @Pending AS SoLichCho, SUM(TienHopLe) AS TienTuBuoiHopLe
 FROM #PhanLoai;
 SELECT MaNV,HoTen,MaCN,TenCN,COUNT_BIG(*) AS SoBuoi,
 SUM(CONVERT(BIGINT,CASE WHEN LyDoBatThuong IS NOT NULL THEN 1 ELSE 0 END)) AS SoBatThuong,
 SUM(TienHopLe) AS TienTuBuoiHopLe
 FROM #PhanLoai GROUP BY MaNV,HoTen,MaCN,TenCN ORDER BY MaNV,MaCN;
 SELECT MaLH,MaNV,MaCN,NgayTap,SoGiaiDoan,SoKhoangMuc,LyDoBatThuong,TienHopLe
 FROM #PhanLoai ORDER BY MaNV,NgayTap,MaLH;
END;
GO
