-- Tài khoản riêng cho web: chỉ gọi được thủ tục, không đọc hay ghi thẳng vào bảng.
-- Chạy trên database demo sau setup_demo.sql, bằng tài khoản quản trị; máy chủ phải cho phép đăng nhập bằng tài khoản SQL:
--   sqlcmd -S <server> -E -d FitLife_Demo -b -v APP_PASSWORD="<mat_khau>" -i sql/setup_app_user.sql
:ON ERROR EXIT
IF DB_NAME() NOT LIKE N'FitLife[_]Demo%' THROW 51990, N'Chỉ chạy trên database FitLife_Demo*', 1;
IF SUSER_ID(N'fitlife_app') IS NULL
    CREATE LOGIN fitlife_app WITH PASSWORD = N'$(APP_PASSWORD)';
ELSE
    ALTER LOGIN fitlife_app WITH PASSWORD = N'$(APP_PASSWORD)';
GO
IF USER_ID(N'fitlife_app') IS NULL CREATE USER fitlife_app FOR LOGIN fitlife_app;
ALTER ROLE a_personnel_operator ADD MEMBER fitlife_app;
ALTER ROLE a_sync_operator ADD MEMBER fitlife_app;
ALTER ROLE fitlife_b ADD MEMBER fitlife_app;
ALTER ROLE C_Operator ADD MEMBER fitlife_app;
ALTER ROLE C_Job ADD MEMBER fitlife_app;
ALTER ROLE fitlife_d ADD MEMBER fitlife_app;
GRANT EXECUTE ON dbo.b_ResetHangDauNam TO fitlife_app;
GRANT EXECUTE ON dbo.x_SoSanh TO fitlife_app;
GRANT EXECUTE ON dbo.x_HoaHongSai TO fitlife_app;
GO
