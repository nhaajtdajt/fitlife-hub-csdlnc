:ON ERROR EXIT
:r sql/demo/d_setup.sql
:r sql/demo/d_seed.sql
GO
:r sql/04_optimize_d.sql
GO
CREATE INDEX IX_C_Demo ON dbo.CHECK_IN(MaCN,ThoiGianRa) INCLUDE(ThoiGianVao);
GO
