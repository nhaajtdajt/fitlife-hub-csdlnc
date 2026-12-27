-- #75: chạy bằng sqlcmd từ thư mục gốc, sau khi có đủ 4 script.
:ON ERROR EXIT
:r sql/01_tables_a.sql
GO
:r sql/01_tables_b.sql
GO
:r sql/01_tables_c.sql
GO
:r sql/01_tables_d.sql
GO
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name IN
('CHI_NHANH','NHAN_VIEN','LICH_SU_CONG_TAC','HOA_HONG_CHI_NHANH',
 'HOI_VIEN','HANG_MUC_CUNG_CAP','GOI_HOI_VIEN','CHECK_IN','LICH_HEN_PT',
 'DANH_GIA_HLV','TON_KHO','HOA_DON','CHI_TIET_HOA_DON'))<>13
    THROW 51105,N'Chưa đủ 13 quan hệ',1;
GO
