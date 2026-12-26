-- NT35 roles are opt-in. No real login/user memberships are assigned.
-- NT24 must still authorize every call through dbo.nt24_AuthorizeA.
IF DATABASE_PRINCIPAL_ID(N'a_admin_operator') IS NULL
 EXEC(N'CREATE ROLE a_admin_operator AUTHORIZATION dbo');
IF DATABASE_PRINCIPAL_ID(N'a_pt_reader') IS NULL
 EXEC(N'CREATE ROLE a_pt_reader AUTHORIZATION dbo');
GO
GRANT EXECUTE ON dbo.a_TraCuuChiNhanh TO a_admin_operator;
GRANT EXECUTE ON dbo.a_ThemChiNhanh TO a_admin_operator;
GRANT EXECUTE ON dbo.a_CapNhatChiNhanh TO a_admin_operator;
GRANT EXECUTE ON dbo.a_TraCuuNhanVien TO a_admin_operator;
GRANT EXECUTE ON dbo.a_CapNhatThongTinNhanVien TO a_admin_operator;
GRANT EXECUTE ON dbo.a_TraCuuLichSuCongTac TO a_admin_operator;
GRANT EXECUTE ON dbo.a_NghiViecNhanVien TO a_admin_operator;
GRANT EXECUTE ON dbo.a_TraCuuNhanVien TO a_pt_reader;
GRANT EXECUTE ON dbo.a_TraCuuLichSuCongTac TO a_pt_reader;
-- The legacy entry points do not enforce the new NT24 identity model.
-- Do not expose them to these new roles until NT24 provides a reviewed facade.
DENY EXECUTE ON dbo.a_TinhHoaHong TO a_admin_operator,a_pt_reader;
DENY EXECUTE ON dbo.a_DieuChuyenPT TO a_admin_operator,a_pt_reader;
DENY EXECUTE ON dbo.a_DongBoChiNhanh TO a_admin_operator,a_pt_reader;
DENY INSERT,UPDATE,DELETE ON dbo.CHI_NHANH TO a_admin_operator,a_pt_reader;
DENY INSERT,UPDATE,DELETE ON dbo.NHAN_VIEN TO a_admin_operator,a_pt_reader;
DENY INSERT,UPDATE,DELETE ON dbo.LICH_SU_CONG_TAC TO a_admin_operator,a_pt_reader;
DENY INSERT,UPDATE,DELETE ON dbo.HOA_HONG_CHI_NHANH TO a_admin_operator,a_pt_reader;
GO
