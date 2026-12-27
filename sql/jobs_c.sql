-- Lệnh cho scheduler, chạy mỗi phút. Không chạy trong transaction bao ngoài.
SET ARITHABORT ON;
EXEC dbo.C_DongPhienQuaHan;
EXEC dbo.C_HoanThanh;
