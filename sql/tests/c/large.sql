-- DB thử mới sau fixture.sql và DDL C, không chạy trong DB chung.
SET XACT_ABORT ON;
IF DB_NAME() NOT LIKE 'FitLifeC[_]Lab[_]%' OR EXISTS(SELECT 1 FROM dbo.CHECK_IN)
    THROW 51200,N'Chỉ chạy trong DB lab mới',1;
INSERT dbo.HOI_VIEN(MaHV) SELECT value FROM GENERATE_SERIES(10001,120000);
INSERT dbo.HANG_MUC_CUNG_CAP VALUES(5,N'Yoga');
DELETE FROM dbo.GOI_HOI_VIEN;
INSERT dbo.GOI_HOI_VIEN
SELECT value,value,IIF(value%5=0,5,1),
       IIF(value>110000,'20250101','20260101'),IIF(value>110000,'20251231','20261231'),NULL
FROM GENERATE_SERIES(1,120000);
INSERT dbo.GOI_HOI_VIEN
SELECT 120000+value,value,2,'20260920','20261219',24 FROM GENERATE_SERIES(1,12000);
INSERT dbo.GOI_HOI_VIEN
SELECT 132000+value,value,3+value%2,'20261213','20261219',1 FROM GENERATE_SERIES(1,68000);
GO
-- 90 ngày. 520 PT, quay vòng giờ, mỗi gói có tối đa 22 lịch, kể cả hủy.
INSERT dbo.LICH_HEN_PT(MaGHV,MaNV,MaCN,NgayTap,ThoiGianBatDau,TrangThai)
SELECT 120001+i%12000,1+i%520,1+(i%520)/45,d.ngay,TIMEFROMPARTS(h.gio,0,0,0,0),
    CASE WHEN i%15=0 THEN 1 WHEN d.ngay>'20261215' OR (d.ngay='20261215' AND h.gio>=19) THEN 0 ELSE 2 END
FROM (SELECT value AS i FROM GENERATE_SERIES(0,259999)) x
CROSS APPLY (SELECT DATEADD(day,i/2900,CONVERT(date,'20260920')) AS ngay) d
CROSS APPLY (SELECT 6+(i/520)%16 AS gio) h;
UPDATE g SET SoBuoiConLai-=r.n FROM dbo.GOI_HOI_VIEN g
JOIN (SELECT MaGHV,COUNT(*) n FROM dbo.LICH_HEN_PT WHERE TrangThai=2 GROUP BY MaGHV) r ON r.MaGHV=g.MaGHV;
INSERT dbo.DANH_GIA_HLV(MaLH,Diem)
SELECT TOP(100000) MaLH,1+MaLH%5 FROM dbo.LICH_HEN_PT WHERE TrangThai=2 ORDER BY MaLH;
GO
-- 80 ngày x 25.000 lượt. 40% vào giờ cao điểm. Ngày cuối giữ 10.000 phiên mở.
DECLARE @day int=0;
WHILE @day<80
BEGIN
    INSERT dbo.CHECK_IN WITH(TABLOCK) (MaGHV,MaCN,ThoiGianVao,ThoiGianRa,ThietBiVao,ThietBiRa)
    SELECT 1+(@day*25000+x.value)%70000,1+(x.value+@day)%12,t.vao,
        CASE WHEN @day<79 OR x.value<15000 THEN DATEADD(minute,60,t.vao) END,
        N'Gate',CASE WHEN @day<79 OR x.value<15000 THEN N'Exit' END
    FROM GENERATE_SERIES(0,24999) x
    CROSS APPLY (SELECT DATEADD(second,
        CASE WHEN x.value<15000 THEN 6*3600+x.value*2
             ELSE 17*3600+(x.value-15000)*IIF(@day=79,7200,10800)/10000 END,
        DATEADD(day,@day-79,CONVERT(datetime2(3),'20261215'))) AS vao) t;
    SET @day+=1;
    IF @day%10=0 CHECKPOINT;
END;
GO
