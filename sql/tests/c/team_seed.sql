-- Chỉ trên DB test FitLife_A59_* mới cài bằng install_gd2.sql.
:ON ERROR EXIT
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
DECLARE @db sysname=DB_NAME(), @ref date=CAST(dbo.C_Now() AS date);
EXEC sys.sp_set_session_context N'A.Dataset', N'Realistic';
EXEC sys.sp_set_session_context N'A.Seed', 20261225;
EXEC sys.sp_set_session_context N'A.ReferenceDate', @ref;
EXEC sys.sp_set_session_context N'A.TargetDatabase', @db;
EXEC sys.sp_set_session_context N'B.ReferenceDate', @ref;
GO
:r sql/06_seed_a.sql
GO
:r sql/06_seed_b.sql
GO
:r sql/06_seed_d.sql
GO
EXEC sys.sp_set_session_context N'C.TeamSeed', 1;
:r sql/tests/c/seed.sql
GO
:r sql/02_indexes_c.sql
GO
