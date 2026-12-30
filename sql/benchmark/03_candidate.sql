-- Executed only in an explicitly prepared benchmark DB. Approved PK/UQ stay enabled.
IF DB_NAME() NOT LIKE N'FitLife[_]A59[_]Bench[_]%'
 AND DB_NAME() NOT LIKE N'FitLife[_]A63[_]Bench[_]%'
 THROW 56303,N'Candidate DDL is restricted to benchmark test databases.',1;
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.LICH_SU_CONG_TAC')
 AND name=N'IX_A63_LSCT_Coverage')
 CREATE NONCLUSTERED INDEX IX_A63_LSCT_Coverage
 ON dbo.LICH_SU_CONG_TAC(MaNV,NgayBatDau) INCLUDE(MaCN,NgayKetThuc);
-- Intentional overlapping prefix for the experiment, not a production recommendation.
-- MaLSCT is already carried by the clustered PK; do not INCLUDE it again.
