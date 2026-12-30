-- SQLCMD ở gốc repo. Chỉ cài trên DB trống SQL Server 2022, compatibility 160.
:ON ERROR EXIT
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO
:r sql/create_tables.sql
:r sql/02_procs_a.sql
GO
:r sql/03_write_procs_a.sql
GO
:r sql/04_indexes_a.sql
GO
:r sql/05_permissions_a.sql
GO
:r sql/06_admin_procs_a.sql
GO
:r sql/02_procs_b.sql
GO
:r sql/03_indexes_b.sql
GO
:r sql/02_indexes_c.sql
GO
:r sql/03_gate_c.sql
GO
:r sql/04_pt_c.sql
GO
:r sql/05_access_c.sql
GO
:r sql/06_reporting_c.sql
GO
:r sql/07_gate_fast_c.sql
GO
:r sql/04_optimize_d.sql
GO
:r sql/02_procs_d.sql
GO
:r sql/03_reports_d.sql
GO

:r sql/11_web_paging.sql
GO
