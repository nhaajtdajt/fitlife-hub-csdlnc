-- Lệnh cho scheduler, chạy mỗi phút. Không chạy trong transaction bao ngoài.
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
EXEC dbo.C_DongPhienQuaHan;
EXEC dbo.C_HoanThanh;
