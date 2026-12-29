-- Trang "Hiệu năng" của web: chạy cùng một câu hỏi theo cách cũ và cách mới, trên cùng dữ liệu, ngay lúc demo.
-- Cách cũ ép bằng gợi ý chỉ mục (INDEX) hoặc viết lại phép tính cũ; không xóa chỉ mục nào nên hệ thống vẫn chạy bình thường.
-- Logical reads lấy từ phiên hiện tại. Số đo chính thức cho báo cáo nằm ở docs/gd2/*/do-hieu-nang.md.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.x_SoSanh @Ma VARCHAR(20), @MaHV INT = NULL, @MaCN INT = 1 AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = DATEADD(HOUR, 7, SYSUTCDATETIME()), @t DATETIME2(7), @r BIGINT, @kq BIGINT, @lan INT = 0, @cach INT, @nv INT;
    DECLARE @DauNam DATE = DATETRUNC(YEAR, @HomNay), @DauThang DATE = DATEADD(MONTH, -1, DATETRUNC(MONTH, @HomNay)), @CuoiThang DATE = DATETRUNC(MONTH, @HomNay);
    DECLARE @do TABLE (Cach INT, Lan INT, Ms FLOAT, Reads BIGINT, KetQua BIGINT);
    IF @MaHV IS NULL SELECT TOP (1) @MaHV = MaHV FROM dbo.GOI_HOI_VIEN WHERE NgayHetHan >= @HomNay ORDER BY MaGHV DESC;
    SELECT TOP (1) @nv = MaNV FROM dbo.LICH_HEN_PT ORDER BY MaLH DESC;
    -- Lượt 0 để nạp dữ liệu vào bộ nhớ, không tính; 5 lượt sau lấy trung vị.
    WHILE @lan <= 5
    BEGIN
        SET @cach = 1;
        WHILE @cach <= 2
        BEGIN
            SELECT @r = logical_reads FROM sys.dm_exec_requests WHERE session_id = @@SPID;
            SET @t = SYSDATETIME();
            IF @Ma = 'hang' AND @cach = 1
                SELECT @kq = ISNULL(SUM(TongTien), 0) FROM dbo.HOA_DON WHERE MaHV = @MaHV AND NgayLap >= @DauNam AND NgayLap < DATEADD(YEAR, 1, @DauNam) OPTION (RECOMPILE);
            ELSE IF @Ma = 'hang'
                SELECT @kq = TongChiTieu FROM dbo.HOI_VIEN WHERE MaHV = @MaHV;
            ELSE IF @Ma = 'goi' AND @cach = 1
                SELECT @kq = COUNT(*) FROM dbo.GOI_HOI_VIEN WITH (INDEX (PK_GOI_HOI_VIEN)) WHERE MaHV = @MaHV AND NgayHetHan >= @HomNay;
            ELSE IF @Ma = 'goi'
                SELECT @kq = COUNT(*) FROM dbo.GOI_HOI_VIEN WHERE MaHV = @MaHV AND NgayHetHan >= @HomNay;
            ELSE IF @Ma = 'doanhthu' AND @cach = 1
                SELECT @kq = ISNULL(SUM(TongTien), 0) FROM dbo.HOA_DON WITH (INDEX (CX_D_Ngay))
                WHERE MaCN = @MaCN AND CONVERT(DATE, DATEADD(DAY, 0, NgayLap)) >= @DauThang AND CONVERT(DATE, DATEADD(DAY, 0, NgayLap)) < @CuoiThang OPTION (EXPAND VIEWS, RECOMPILE);
            ELSE IF @Ma = 'doanhthu'
                SELECT @kq = ISNULL(SUM(ThucThu), 0) FROM dbo.d_TheoNgay WITH (NOEXPAND) WHERE MaCN = @MaCN AND Ngay >= @DauThang AND Ngay < @CuoiThang;
            ELSE IF @Ma = 'lichpt' AND @cach = 1
                SELECT @kq = COUNT(*) FROM dbo.LICH_HEN_PT WITH (INDEX (1)) WHERE MaNV = @nv AND NgayTap >= @HomNay AND TrangThai <> 1;
            ELSE IF @Ma = 'lichpt'
                SELECT @kq = COUNT(*) FROM dbo.LICH_HEN_PT WHERE MaNV = @nv AND NgayTap >= @HomNay AND TrangThai <> 1;
            ELSE
                THROW 51991, N'Không có phép so sánh này', 1;
            INSERT @do SELECT @cach, @lan, DATEDIFF(MICROSECOND, @t, SYSDATETIME()) / 1000.0, logical_reads - @r, @kq FROM sys.dm_exec_requests WHERE session_id = @@SPID;
            SET @cach += 1;
        END;
        SET @lan += 1;
    END;
    SELECT DISTINCT Cach, PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY Ms) OVER (PARTITION BY Cach) AS Ms,
           PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY Reads) OVER (PARTITION BY Cach) AS LogicalReads, MAX(KetQua) OVER (PARTITION BY Cach) AS KetQua
    FROM @do WHERE Lan > 0 ORDER BY Cach;
END;
GO
-- Vấn đề 5: tính hoa hồng theo chi nhánh hiện tại (sai) so với chi nhánh tại ngày dạy (đúng).
CREATE OR ALTER PROCEDURE dbo.x_HoaHongSai @Nam INT, @Thang INT AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Tu DATE = DATEFROMPARTS(@Nam, @Thang, 1);
    SELECT l.MaNV, l.MaCN AS CNDay, n.MaCNHienTai AS CNHienTai, d.MucHoaHongMoiBuoi AS Dung, s.MucHoaHongMoiBuoi AS Sai
    INTO #b FROM dbo.LICH_HEN_PT AS l JOIN dbo.NHAN_VIEN AS n ON n.MaNV = l.MaNV
    JOIN dbo.HOA_HONG_CHI_NHANH AS d ON d.MaCN = l.MaCN AND d.NgayBatDau <= l.NgayTap AND (d.NgayKetThuc IS NULL OR d.NgayKetThuc >= l.NgayTap)
    LEFT JOIN dbo.HOA_HONG_CHI_NHANH AS s ON s.MaCN = n.MaCNHienTai AND s.NgayBatDau <= l.NgayTap AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc >= l.NgayTap)
    WHERE l.TrangThai = 2 AND l.NgayTap >= @Tu AND l.NgayTap < DATEADD(MONTH, 1, @Tu);
    SELECT COUNT(*) AS SoBuoi, SUM(IIF(CNDay <> ISNULL(CNHienTai, 0), 1, 0)) AS BuoiSaiChiNhanh,
           COUNT(DISTINCT IIF(CNDay <> ISNULL(CNHienTai, 0), MaNV, NULL)) AS PTBiAnhHuong,
           SUM(Dung) AS TienDung, SUM(ISNULL(Sai, 0)) AS TienSai FROM #b;
    SELECT TOP (10) b.MaNV, n.HoTen, SUM(IIF(b.CNDay <> ISNULL(b.CNHienTai, 0), 1, 0)) AS BuoiSai, COUNT(*) AS SoBuoi, SUM(b.Dung) AS TienDung, SUM(ISNULL(b.Sai, 0)) AS TienSai
    FROM #b AS b JOIN dbo.NHAN_VIEN AS n ON n.MaNV = b.MaNV GROUP BY b.MaNV, n.HoTen
    HAVING SUM(IIF(b.CNDay <> ISNULL(b.CNHienTai, 0), 1, 0)) > 0 ORDER BY ABS(SUM(b.Dung) - SUM(ISNULL(b.Sai, 0))) DESC;
END;
GO
