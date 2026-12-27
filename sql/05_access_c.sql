-- Quyền nghiệp vụ qua ownership chaining (các bảng và thủ tục cùng chủ dbo).
IF DATABASE_PRINCIPAL_ID('C_Operator') IS NULL CREATE ROLE C_Operator;
IF DATABASE_PRINCIPAL_ID('C_Job') IS NULL CREATE ROLE C_Job;
DENY INSERT,UPDATE,DELETE ON dbo.CHECK_IN TO C_Operator,C_Job;
DENY INSERT,UPDATE,DELETE ON dbo.LICH_HEN_PT TO C_Operator,C_Job;
DENY INSERT,UPDATE,DELETE ON dbo.DANH_GIA_HLV TO C_Operator,C_Job;
GRANT EXECUTE ON dbo.C_TraQuyen TO C_Operator;
GRANT EXECUTE ON dbo.C_Vao TO C_Operator;
GRANT EXECUTE ON dbo.C_Ra TO C_Operator;
GRANT EXECUTE ON dbo.C_HienDien TO C_Operator;
GRANT EXECUTE ON dbo.C_LichTrong TO C_Operator;
GRANT EXECUTE ON dbo.C_Dat TO C_Operator;
GRANT EXECUTE ON dbo.C_Huy TO C_Operator;
GRANT EXECUTE ON dbo.C_DanhGia TO C_Operator;
GRANT EXECUTE ON dbo.C_LichSu TO C_Operator;
GRANT EXECUTE ON dbo.C_HieuSuat TO C_Operator;
GRANT EXECUTE ON dbo.C_DongNgay TO C_Job;
GRANT EXECUTE ON dbo.C_HoanThanh TO C_Job;
GO
GRANT EXECUTE ON dbo.C_DongPhienQuaHan TO C_Job;
GRANT EXECUTE ON dbo.C_TraQuyenLoat TO C_Operator;
