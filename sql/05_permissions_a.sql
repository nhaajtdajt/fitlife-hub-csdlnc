-- Opt-in role; do not assign users automatically. Existing administrative owners are unaffected.
IF DATABASE_PRINCIPAL_ID(N'a_personnel_operator') IS NULL
 EXEC(N'CREATE ROLE a_personnel_operator AUTHORIZATION dbo');
GO
GRANT EXECUTE ON dbo.a_TinhHoaHong TO a_personnel_operator;
GRANT EXECUTE ON dbo.a_DieuChuyenPT TO a_personnel_operator;
IF DATABASE_PRINCIPAL_ID(N'a_sync_operator') IS NULL
 EXEC(N'CREATE ROLE a_sync_operator AUTHORIZATION dbo');
GO
REVOKE EXECUTE ON dbo.a_DongBoChiNhanh FROM a_personnel_operator;
GRANT EXECUTE ON dbo.a_DongBoChiNhanh TO a_sync_operator;
DENY INSERT,UPDATE,DELETE ON dbo.LICH_SU_CONG_TAC TO a_personnel_operator;
DENY INSERT,UPDATE,DELETE ON dbo.NHAN_VIEN TO a_personnel_operator;
DENY INSERT,UPDATE,DELETE ON dbo.HOA_HONG_CHI_NHANH TO a_personnel_operator;
DENY INSERT,UPDATE,DELETE ON dbo.CHI_NHANH TO a_personnel_operator;
DENY INSERT,UPDATE,DELETE ON dbo.LICH_SU_CONG_TAC TO a_sync_operator;
DENY INSERT,UPDATE,DELETE ON dbo.NHAN_VIEN TO a_sync_operator;
DENY INSERT,UPDATE,DELETE ON dbo.HOA_HONG_CHI_NHANH TO a_sync_operator;
DENY INSERT,UPDATE,DELETE ON dbo.CHI_NHANH TO a_sync_operator;
GO
