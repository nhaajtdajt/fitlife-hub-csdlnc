-- Dựng database demo đủ 13 bảng, thủ tục và dữ liệu khớp nhau của cả bốn module, dùng cho web và buổi trình bày.
-- Chạy từ thư mục gốc, trên database TRỐNG tên FitLife_Demo*, SQL Server 2022 (compatibility 160):
--   sqlcmd -S <server> -E -Q "CREATE DATABASE FitLife_Demo"
--   sqlcmd -S <server> -E -d FitLife_Demo -f 65001 -I -b -i sql/setup_demo.sql
-- Dữ liệu tính theo ngày chạy: nên dựng lại trong vài ngày trước khi demo.
:ON ERROR EXIT
IF DB_NAME() NOT LIKE N'FitLife[_]Demo%' THROW 51990, N'Chỉ chạy trên database FitLife_Demo*', 1;
GO
:r sql/install_gd2.sql
GO
:r sql/09_so_sanh.sql
GO
SET NOCOUNT ON;
DECLARE @db SYSNAME = DB_NAME(), @ref DATE = dbo.C_Now();
EXEC sys.sp_set_session_context N'A.Dataset', N'Realistic';
EXEC sys.sp_set_session_context N'A.Seed', 20261225;
EXEC sys.sp_set_session_context N'A.ReferenceDate', @ref;
EXEC sys.sp_set_session_context N'A.TargetDatabase', @db;
EXEC sys.sp_set_session_context N'B.ReferenceDate', @ref;
EXEC sys.sp_set_session_context N'C.TeamSeed', 1;
GO
:r sql/06_seed_a.sql
GO
:r sql/06_seed_b.sql
GO
:r sql/06_seed_d.sql
GO
:r sql/07_seed_hoa_don_b.sql
GO
:r sql/tests/c/seed.sql
GO
:r sql/08_seed_lich_pt.sql
GO
:r sql/08_seed_luot_vao.sql
GO
:r sql/10_ten_demo.sql
GO
:r sql/02_indexes_c.sql
GO
:r sql/tests/05_seed_b.test.sql
GO
PRINT N'Đã dựng xong database demo.';
