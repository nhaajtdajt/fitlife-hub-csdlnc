-- Benchmark fixture ONLY. Not the official C schema/generator or integration proof.
-- Requires A seeded, @MonthStart DATE, @MockRows INT. Never installs in project DBs.
IF DB_NAME() NOT LIKE N'FitLife[_]A59[_]Bench[_]%'
 THROW 56300,N'Mock requires a newly created benchmark test database.',1;
IF OBJECT_ID(N'dbo.LICH_HEN_PT') IS NOT NULL
 THROW 56301,N'Existing C data must not be replaced.',1;
CREATE TABLE dbo.LICH_HEN_PT
(
 MaLH INT NOT NULL CONSTRAINT PK_A63_MOCK_LICH_HEN_PT PRIMARY KEY,
 MaNV INT NOT NULL REFERENCES dbo.NHAN_VIEN(MaNV),
 MaCN INT NOT NULL REFERENCES dbo.CHI_NHANH(MaCN),
 NgayTap DATE NOT NULL, ThoiGianBatDau TIME(0) NOT NULL,
 TrangThai TINYINT NOT NULL CHECK(TrangThai IN(0,1,2))
);
SELECT MaNV,ROW_NUMBER() OVER(ORDER BY MaNV)-1 AS RN INTO #PT
 FROM dbo.NHAN_VIEN WHERE ChucVu=N'PT';
DECLARE @PTCount INT=(SELECT COUNT(*) FROM #PT),@Days INT=DAY(EOMONTH(@MonthStart));
IF @MockRows<70000 OR @MockRows>@PTCount*@Days*6
 THROW 56302,N'Mock row count outside available nonoverlapping slots.',1;
;WITH D AS(SELECT n FROM(VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9))v(n)),
 N AS(SELECT TOP(@MockRows) ROW_NUMBER() OVER(ORDER BY a.n,b.n,c.n,d.n,e.n)-1 AS n
 FROM D a CROSS JOIN D b CROSS JOIN D c CROSS JOIN D d CROSS JOIN D e)
INSERT dbo.LICH_HEN_PT(MaLH,MaNV,MaCN,NgayTap,ThoiGianBatDau,TrangThai)
 SELECT CONVERT(INT,n.n+1),p.MaNV,s.MaCN,dt.Day,
 CONVERT(TIME(0),DATEADD(hour,6+2*CONVERT(INT,n.n/(@Days*@PTCount)),CONVERT(DATETIME2(0),'20000101'))),
 CONVERT(TINYINT,CASE WHEN n.n%100<90 THEN 2 WHEN n.n%100<97 THEN 1 ELSE 0 END)
 FROM N n JOIN #PT p ON p.RN=((n.n/@Days)*17)%@PTCount
 CROSS APPLY(SELECT DATEADD(day,CONVERT(INT,n.n%@Days),@MonthStart) AS Day)dt
 JOIN dbo.LICH_SU_CONG_TAC s ON s.MaNV=p.MaNV AND s.NgayBatDau<=dt.Day
 AND(s.NgayKetThuc IS NULL OR s.NgayKetThuc>=dt.Day);
DROP TABLE #PT;
