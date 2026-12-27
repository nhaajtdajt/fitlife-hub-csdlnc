-- Dùng trên bản sao benchmark có A/B và ba bảng C trống.
-- Chọn theo khóa thật. Không giả định các mã liên tiếp.
SET XACT_ABORT ON;
BEGIN TRAN;
IF EXISTS(SELECT 1 FROM dbo.CHECK_IN) OR EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT)
    THROW 51100,N'Cần bảng C trống',1;
DECLARE @end date=CAST(dbo.C_Now() AS date);
-- Dữ liệu B có nhiều gói trên cùng hội viên. Giảm số người mỗi ngày.
DECLARE @days int=IIF(SESSION_CONTEXT(N'C.TeamSeed') IS NULL,10,20);
DECLARE @daily int=70000/@days;
;WITH goi AS (
    SELECT g.MaGHV,g.MaHV,ROW_NUMBER() OVER(PARTITION BY MaHV ORDER BY NgayHetHan,MaGHV) AS r
    FROM dbo.GOI_HOI_VIEN g JOIN dbo.HANG_MUC_CUNG_CAP m ON g.MaHM=m.MaHM
    WHERE m.LoaiHangMuc=N'PT' AND g.NgayKichHoat<=DATEADD(day,-@days,@end)
        AND g.NgayHetHan>=DATEADD(day,-1,@end) AND g.SoBuoiConLai>=@days
)
SELECT TOP(@daily) MaGHV,ROW_NUMBER() OVER(ORDER BY MaHV) AS i INTO #pt
FROM goi WHERE r=1 ORDER BY MaHV;
CREATE UNIQUE CLUSTERED INDEX pt_i ON #pt(i);
IF (SELECT COUNT(*) FROM #pt)<@daily THROW 51101,N'Không đủ hội viên có gói PT phù hợp',1;
DECLARE @day date=DATEADD(day,-@days,@end);
WHILE @day<@end
BEGIN
    ;WITH slots AS (
        SELECT TOP(@daily) c.MaCN,k.MaNV,k.Gio,ROW_NUMBER() OVER(ORDER BY k.Gio,k.MaNV) AS i
        FROM dbo.CHI_NHANH c CROSS APPLY dbo.C_Khung(c.MaCN,@day) k
        ORDER BY k.Gio,k.MaNV
    )
    INSERT dbo.LICH_HEN_PT(MaGHV,MaNV,MaCN,NgayTap,ThoiGianBatDau,TrangThai)
    SELECT p.MaGHV,s.MaNV,s.MaCN,@day,s.Gio,2 FROM slots s JOIN #pt p ON p.i=s.i;
    IF @@ROWCOUNT<>@daily THROW 51102,N'Thiếu khung PT hợp lệ mỗi ngày',1;
    SET @day=DATEADD(day,1,@day);
END;
UPDATE g SET SoBuoiConLai-=@days FROM dbo.GOI_HOI_VIEN g JOIN #pt p ON p.MaGHV=g.MaGHV;
INSERT dbo.DANH_GIA_HLV(MaLH,Diem) SELECT MaLH,1+MaLH%5 FROM dbo.LICH_HEN_PT;
SELECT TOP(1000) g.MaGHV,ROW_NUMBER() OVER(ORDER BY g.MaGHV) AS i INTO #gym
FROM dbo.GOI_HOI_VIEN g JOIN dbo.HANG_MUC_CUNG_CAP m ON g.MaHM=m.MaHM
WHERE m.LoaiHangMuc=N'Gym' AND g.NgayKichHoat<=DATEADD(day,-70,@end)
 AND g.NgayHetHan>=@end AND g.SoBuoiConLai IS NULL ORDER BY g.MaGHV;
IF @@ROWCOUNT<>1000 THROW 51103,N'Cần 1000 gói Gym đủ hạn 70 ngày',1;
;WITH cn AS (
    SELECT MaCN,ROW_NUMBER() OVER(ORDER BY MaCN) AS i,COUNT(*) OVER() AS n
    FROM dbo.CHI_NHANH WHERE GioMoCua<='07:00' AND GioDongCua>='20:00'
)
INSERT dbo.CHECK_IN(MaGHV,MaCN,ThoiGianVao,ThoiGianRa,ThietBiVao,ThietBiRa)
SELECT g.MaGHV,c.MaCN,t.vao,CASE WHEN d.value>0 THEN DATEADD(hour,1,t.vao) END,
       N'Gate',CASE WHEN d.value>0 THEN N'Exit' END
FROM #gym g JOIN cn c ON c.i=1+(g.i-1)%c.n CROSS JOIN GENERATE_SERIES(0,70) d
CROSS APPLY (SELECT DATEADD(hour,CASE WHEN d.value=0 THEN 7 ELSE 7+g.i%12 END,
        CAST(DATEADD(day,-d.value,@end) AS datetime2))) t(vao)
WHERE d.value>0 OR g.i<=100;
IF @@ROWCOUNT<>70100 THROW 51104,N'Thiếu dữ liệu cổng',1;
DROP TABLE #pt,#gym;
COMMIT;
GO
