-- Install after 09,10. Opt-in only; a service identity still needs NT24 authorization.
IF DATABASE_PRINCIPAL_ID(N'a_salary_service') IS NULL EXEC(N'CREATE ROLE a_salary_service AUTHORIZATION dbo');
GO
GRANT EXECUTE ON dbo.a_KhoiTaoLichSuLuong TO a_salary_service;
GRANT EXECUTE ON dbo.a_DongBoLuongHienTai TO a_salary_service;
GRANT EXECUTE ON dbo.a_TiepNhanNhanVien TO a_admin_operator;
GRANT EXECUTE ON dbo.a_TraCuuLichSuLuong TO a_admin_operator,a_pt_reader;
GRANT EXECUTE ON dbo.a_LenLichLuong TO a_admin_operator;
GRANT EXECUTE ON dbo.a_HuyLichLuong TO a_admin_operator;
GRANT EXECUTE ON dbo.a_TraCuuLichSuMucHoaHong TO a_admin_operator;
GRANT EXECUTE ON dbo.a_LenLichMucHoaHong TO a_admin_operator;
GRANT EXECUTE ON dbo.a_HuyLichMucHoaHong TO a_admin_operator;
DENY INSERT,UPDATE,DELETE ON dbo.LICH_SU_LUONG TO a_admin_operator,a_pt_reader,a_salary_service,a_personnel_operator,a_sync_operator;
DENY INSERT,UPDATE,DELETE ON dbo.A_LICH_SU_HUY TO a_admin_operator,a_pt_reader,a_salary_service,a_personnel_operator,a_sync_operator;
DENY INSERT,UPDATE,DELETE ON dbo.A_LUONG_CHUYEN_DOI TO a_admin_operator,a_pt_reader,a_salary_service,a_personnel_operator,a_sync_operator;
DENY INSERT,UPDATE,DELETE ON dbo.NHAN_VIEN TO a_salary_service;
DENY INSERT,UPDATE,DELETE ON dbo.LICH_SU_CONG_TAC TO a_salary_service;
DENY INSERT,UPDATE,DELETE ON dbo.HOA_HONG_CHI_NHANH TO a_salary_service;
DENY INSERT,UPDATE,DELETE ON dbo.CHI_NHANH TO a_salary_service;
GO
GRANT EXECUTE ON dbo.a_TraCuuLuongHienTai TO a_admin_operator,a_pt_reader;
GO
