CREATE OR ALTER FUNCTION dbo.C_Now() RETURNS datetime2(3)
AS BEGIN RETURN DATEADD(hour,7,SYSUTCDATETIME()); END;
GO
-- Dùng cùng quy tắc cho tra cứu và giao dịch quét.
CREATE OR ALTER FUNCTION dbo.C_Quyen(@MaGHV int,@Ngay date)
RETURNS TABLE AS RETURN
SELECT g.MaGHV,g.MaHV,g.SoBuoiConLai,
    CASE WHEN m.LoaiHangMuc NOT IN (N'Gym',N'Yoga',N'Spa',N'Vé lượt') THEN N'Loại gói không dùng tại cổng'
         WHEN @Ngay NOT BETWEEN g.NgayKichHoat AND g.NgayHetHan THEN N'Gói ngoài hạn'
         WHEN g.SoBuoiConLai<=0 OR (m.LoaiHangMuc IN (N'Spa',N'Vé lượt') AND g.SoBuoiConLai IS NULL)
              THEN N'Hết lượt' END AS LyDo
FROM dbo.GOI_HOI_VIEN g JOIN dbo.HANG_MUC_CUNG_CAP m ON m.MaHM=g.MaHM
WHERE g.MaGHV=@MaGHV;
GO
CREATE OR ALTER PROCEDURE dbo.C_TraQuyen @MaGHV int AS
BEGIN
    SET NOCOUNT ON;
    SELECT MaGHV,MaHV,SoBuoiConLai,LyDo FROM dbo.C_Quyen(@MaGHV,dbo.C_Now());
    IF @@ROWCOUNT=0 THROW 51000,N'Mã gói không tồn tại',1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_Vao @MaGHV int,@MaCN int,@ThietBi nvarchar(100) AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRAN;
    DECLARE @t datetime2(3)=dbo.C_Now(),@loi nvarchar(200),@con int;
    -- Vào sau giờ đóng cửa thì job cuối ngày không đóng được phiên. Sai mã chi nhánh do khóa ngoại chặn.
    IF EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaCN=@MaCN AND (CAST(@t AS time)<GioMoCua OR CAST(@t AS time)>=GioDongCua))
        THROW 51022,N'Ngoài giờ mở cửa',1;
    SELECT @con=SoBuoiConLai FROM dbo.GOI_HOI_VIEN WITH(UPDLOCK,HOLDLOCK) WHERE MaGHV=@MaGHV;
    SELECT @loi=LyDo FROM dbo.C_Quyen(@MaGHV,@t);
    IF @@ROWCOUNT=0 THROW 51000,N'Mã gói không tồn tại',1;
    IF @loi IS NOT NULL THROW 51001,@loi,1;
    IF @con IS NOT NULL
    BEGIN
        UPDATE dbo.GOI_HOI_VIEN SET SoBuoiConLai=SoBuoiConLai-1 WHERE MaGHV=@MaGHV AND SoBuoiConLai>0;
        IF @@ROWCOUNT<>1 THROW 51002,N'Không còn lượt',1;
    END;
    INSERT dbo.CHECK_IN(MaGHV,MaCN,ThoiGianVao,ThietBiVao) VALUES(@MaGHV,@MaCN,@t,@ThietBi);
    COMMIT;
    SELECT CAST(SCOPE_IDENTITY() AS bigint) AS MaCI;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_Ra @MaGHV int,@ThietBi nvarchar(100) AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NULLIF(TRIM(@ThietBi),N'') IS NULL THROW 51003,N'Thiếu thiết bị ra',1;
    DECLARE @hv int=(SELECT MaHV FROM dbo.GOI_HOI_VIEN WHERE MaGHV=@MaGHV),@t datetime2(3)=dbo.C_Now();
    IF @hv IS NULL THROW 51000,N'Mã gói không tồn tại',1;
    ;WITH phien AS (
        SELECT c.ThoiGianRa,c.ThietBiRa,ROW_NUMBER() OVER(ORDER BY c.ThoiGianVao DESC,c.MaCI DESC) AS rn
        FROM dbo.CHECK_IN c WITH(UPDLOCK) JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=c.MaGHV
        WHERE g.MaHV=@hv AND c.ThoiGianRa IS NULL
    )
    UPDATE phien SET ThoiGianRa=@t,ThietBiRa=CASE WHEN rn=1 THEN @ThietBi END;
    SELECT @@ROWCOUNT AS SoPhienDong;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_DongNgay @MaCN int,@Ngay date AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dong datetime2(3)=(SELECT DATEADD(day,DATEDIFF(day,'19000101',@Ngay),CAST(GioDongCua AS datetime2(3)))
        FROM dbo.CHI_NHANH WHERE MaCN=@MaCN);
    IF @dong IS NULL OR @dong>dbo.C_Now() THROW 51004,N'Chưa đến giờ đóng cửa hoặc sai chi nhánh',1;
    UPDATE dbo.CHECK_IN SET ThoiGianRa=@dong,ThietBiRa=NULL
    WHERE MaCN=@MaCN AND ThoiGianVao>=@Ngay AND ThoiGianVao<@dong AND ThoiGianRa IS NULL;
    SELECT @@ROWCOUNT AS SoPhienDong;
END;
GO
CREATE OR ALTER PROCEDURE dbo.C_HienDien @MaCN int,@T datetime2(3)=NULL AS
BEGIN
    SET NOCOUNT ON;
    SET @T=ISNULL(@T,dbo.C_Now());
    SELECT c.MaCI,g.MaHV,c.ThoiGianVao,n.SucChua,COUNT_BIG(*) OVER() AS SoPhien,v.HoTen,c.MaGHV,c.ThietBiVao
    FROM dbo.CHECK_IN c JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=c.MaGHV JOIN dbo.HOI_VIEN v ON v.MaHV=g.MaHV
    JOIN dbo.CHI_NHANH n ON n.MaCN=c.MaCN
    WHERE c.MaCN=@MaCN AND c.ThoiGianVao<=@T AND (c.ThoiGianRa IS NULL OR c.ThoiGianRa>@T);
END;
GO
-- Quét bù các ngày đã qua giờ đóng cửa, kể cả khi bộ lập lịch nghỉ nhiều ngày.
CREATE OR ALTER PROCEDURE dbo.C_DongPhienQuaHan AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t datetime2(3)=dbo.C_Now();
    UPDATE c SET ThoiGianRa=d.dong,ThietBiRa=NULL
    FROM dbo.CHECK_IN c JOIN dbo.CHI_NHANH n ON n.MaCN=c.MaCN
    CROSS APPLY(SELECT DATEADD(day,DATEDIFF(day,'19000101',c.ThoiGianVao),
                              CAST(n.GioDongCua AS datetime2(3)))) d(dong)
    WHERE c.ThoiGianRa IS NULL AND c.ThoiGianVao<d.dong AND d.dong<=@t;
    SELECT @@ROWCOUNT AS SoPhienDong;
END;
GO
-- Chỉ đọc. C_Vao vẫn phải xác thực lại trong giao dịch ghi.
CREATE OR ALTER PROCEDURE dbo.C_TraQuyenLoat @DanhSach nvarchar(max),@ChiQuyen bit=0 AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(ISJSON(@DanhSach, ARRAY),0)<>1
        THROW 51005,N'Cần mảng JSON mã gói',1;
    DECLARE @ngay date=dbo.C_Now();
    IF @ChiQuyen=1
    BEGIN
        -- Trả đúng một ký tự cho từng vị trí, kể cả mã lặp hoặc không tồn tại.
        SELECT ISNULL(STRING_AGG(CONVERT(varchar(max),
                   IIF(q.MaGHV IS NOT NULL AND q.LyDo IS NULL,'1','0')),'')
                   WITHIN GROUP (ORDER BY CONVERT(int,j.[key])),'') AS Quyen
        FROM OPENJSON(@DanhSach) j
        OUTER APPLY dbo.C_Quyen(CASE WHEN j.[type]=2 THEN TRY_CONVERT(int,j.value) END,@ngay) q;
        RETURN;
    END;
    SELECT CONVERT(int,j.[key]) AS ViTri, q.MaGHV,q.MaHV,q.SoBuoiConLai,
           CASE WHEN q.MaGHV IS NULL THEN N'Mã gói không tồn tại' ELSE q.LyDo END AS LyDo
    FROM OPENJSON(@DanhSach) j
    OUTER APPLY dbo.C_Quyen(CASE WHEN j.[type]=2 THEN TRY_CONVERT(int,j.value) END,@ngay) q;
END;
GO
