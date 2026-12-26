-- A63_CURRENT
SELECT MaLSCT,MaNV,MaCN,NgayBatDau,NgayKetThuc
FROM dbo.LICH_SU_CONG_TAC
WHERE MaNV=@MaNV AND NgayBatDau<=@ReferenceDate
 AND(NgayKetThuc IS NULL OR NgayKetThuc>=@ReferenceDate);
-- A63_AT_DATE
-- Two teaching dates, before/after the mid-month transfer; count detects overlap.
SELECT d.NgayTap,g.SoGiaiDoan,g.MaCN
FROM(VALUES(DATEADD(day,9,@MonthStart)),(DATEADD(day,19,@MonthStart)))d(NgayTap)
OUTER APPLY(SELECT COUNT_BIG(*) AS SoGiaiDoan,MIN(s.MaCN) AS MaCN
 FROM dbo.LICH_SU_CONG_TAC s WHERE s.MaNV=@MaNV AND s.NgayBatDau<=d.NgayTap
 AND(s.NgayKetThuc IS NULL OR s.NgayKetThuc>=d.NgayTap))g
ORDER BY d.NgayTap;
-- A63_MONTH_PT
EXEC dbo.a_TinhHoaHong @Nam=@Year,@Thang=@Month,@MaNV=@MaNV,@MaCN=NULL;
-- A63_MONTH_ALL
EXEC dbo.a_TinhHoaHong @Nam=@Year,@Thang=@Month,@MaNV=NULL,@MaCN=NULL;
