-- CHECK_IN GIẢ để đo báo cáo lấp đầy khi module C chưa bàn giao. Không dùng làm dữ liệu chính thức của C.
-- 25.000 phiên/ngày x 60 ngày = 1.500.000 dòng, 40% vào trong 17h-20h, mỗi phiên 45-135 phút, ra trước 22h.
SET NOCOUNT ON;
IF DB_NAME() NOT LIKE '%[_]Bench%' THROW 51593, N'Chỉ chạy trên database đo', 1;
CREATE TABLE dbo.CHECK_IN (MaCI BIGINT IDENTITY PRIMARY KEY, MaCN INT NOT NULL REFERENCES dbo.CHI_NHANH, ThoiGianVao DATETIME2(0) NOT NULL, ThoiGianRa DATETIME2(0) NULL);
DECLARE @Dau DATETIME2(0) = DATEADD(DAY, -60, CONVERT(DATE, DATEADD(HOUR, 7, SYSUTCDATETIME())));
INSERT dbo.CHECK_IN (MaCN, ThoiGianVao, ThoiGianRa)
SELECT 1 + r / 7 % 12, v.Vao, IIF(DATEADD(MINUTE, 45 + r / 13 % 91, v.Vao) > DATEADD(HOUR, 22, x.Ngay), DATEADD(HOUR, 22, x.Ngay), DATEADD(MINUTE, 45 + r / 13 % 91, v.Vao))
FROM (SELECT DATEADD(DAY, d.value, @Dau) AS Ngay, ABS(CONVERT(BIGINT, CHECKSUM(HASHBYTES('MD5', CONCAT('ci', d.value, '|', i.value))))) AS r
      FROM GENERATE_SERIES(0, 59) AS d CROSS JOIN GENERATE_SERIES(1, 25000) AS i) AS x
CROSS APPLY (SELECT DATEADD(SECOND, IIF(r % 10 < 4, 61200 + r / 100 % 10800, 21600 + r / 100 % 39600), x.Ngay) AS Vao) AS v
ORDER BY v.Vao;
GO
