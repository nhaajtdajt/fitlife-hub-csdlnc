-- Validate benchmark inputs; read-only, no correction of C data.
IF (SELECT COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=@MaNV
 AND NgayBatDau<=@ReferenceDate AND NgayKetThuc IS NULL)<>1
 THROW 56313,N'Selected PT needs one open interval at the reference date for the write probe.',1;
IF OBJECT_ID('dbo.LICH_HEN_PT',N'U') IS NULL THROW 56304,N'C table missing.',1;
IF EXISTS(SELECT 1 FROM(VALUES('MaLH','int'),('MaNV','int'),('MaCN','int'),
 ('NgayTap','date'),('ThoiGianBatDau','time'),('TrangThai','tinyint'))v(Col,Typ)
 LEFT JOIN sys.columns c ON c.object_id=OBJECT_ID('dbo.LICH_HEN_PT') AND c.name=v.Col
 WHERE c.column_id IS NULL OR TYPE_NAME(c.user_type_id)<>v.Typ OR c.is_nullable=1
 OR(c.name='ThoiGianBatDau' AND c.scale<>0))
 THROW 56305,N'C contract column/type/nullability mismatch; coordinate with C.',1;
IF (SELECT COUNT_BIG(*) FROM dbo.LICH_HEN_PT)<70000 THROW 56306,N'At least 70000 C rows required.',1;
IF EXISTS(SELECT MaLH FROM dbo.LICH_HEN_PT GROUP BY MaLH HAVING COUNT_BIG(*)>1)
 THROW 56307,N'Duplicate appointment identity.',1;
IF EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT l LEFT JOIN dbo.NHAN_VIEN n ON n.MaNV=l.MaNV
 LEFT JOIN dbo.CHI_NHANH c ON c.MaCN=l.MaCN OUTER APPLY
 (SELECT COUNT_BIG(*) AS Cnt,MIN(s.MaCN) AS MaCN FROM dbo.LICH_SU_CONG_TAC s
 WHERE s.MaNV=l.MaNV AND s.NgayBatDau<=l.NgayTap AND(s.NgayKetThuc IS NULL OR s.NgayKetThuc>=l.NgayTap))g
 OUTER APPLY(SELECT COUNT_BIG(*) AS Cnt FROM dbo.HOA_HONG_CHI_NHANH h
 WHERE h.MaCN=l.MaCN AND h.NgayBatDau<=l.NgayTap AND(h.NgayKetThuc IS NULL OR h.NgayKetThuc>=l.NgayTap))h
 WHERE n.MaNV IS NULL OR n.ChucVu<>N'PT' OR c.MaCN IS NULL OR g.Cnt<>1
 OR g.MaCN<>l.MaCN OR h.Cnt<>1 OR l.TrangThai NOT IN(0,1,2))
 THROW 56308,N'Invalid employee/branch/history/rate/status in appointment source.',1;
IF EXISTS(SELECT MaNV,NgayTap,ThoiGianBatDau FROM dbo.LICH_HEN_PT WHERE TrangThai<>1
 GROUP BY MaNV,NgayTap,ThoiGianBatDau HAVING COUNT(*)>1)
 THROW 56309,N'Overlapping active appointment slots.',1;
IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id IN(OBJECT_ID('dbo.LICH_HEN_PT'),
 OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH'))
 AND(is_disabled=1 OR is_not_trusted=1))
 OR EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id IN(OBJECT_ID('dbo.LICH_HEN_PT'),
 OBJECT_ID('dbo.NHAN_VIEN'),OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH'),OBJECT_ID('dbo.CHI_NHANH'))
 AND(is_disabled=1 OR is_not_trusted=1))
 THROW 56310,N'Disabled/untrusted integrity constraints.',1;
IF NOT EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT WHERE TrangThai=2 AND NgayTap>=@MonthStart AND NgayTap<DATEADD(month,1,@MonthStart))
 OR NOT EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT WHERE TrangThai<>2 AND NgayTap>=@MonthStart AND NgayTap<DATEADD(month,1,@MonthStart))
 THROW 56311,N'Both completed and noncompleted appointments are required in the month.',1;
IF NOT EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT l JOIN dbo.LICH_SU_CONG_TAC s ON s.MaNV=l.MaNV
 WHERE l.MaNV=@MaNV AND l.TrangThai=2 AND s.NgayBatDau>@MonthStart
 AND s.NgayBatDau<DATEADD(month,1,@MonthStart) AND l.NgayTap>=s.NgayBatDau)
 OR NOT EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT l JOIN dbo.LICH_SU_CONG_TAC s ON s.MaNV=l.MaNV
 WHERE l.MaNV=@MaNV AND l.TrangThai=2 AND s.NgayKetThuc>=@MonthStart
 AND s.NgayKetThuc<DATEADD(month,1,@MonthStart) AND l.NgayTap<=s.NgayKetThuc)
 THROW 56312,N'Selected PT must have completed appointments on both sides of a transfer.',1;
