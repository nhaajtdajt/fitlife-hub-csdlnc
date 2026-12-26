-- Chạy bằng sqlcmd -b từ thư mục gốc, chỉ trên máy demo.
:ON ERROR EXIT
IF DB_ID('FitLife_D_Kiet_Demo') IS NOT NULL THROW 51000,N'Database demo đã tồn tại',1;
CREATE DATABASE FitLife_D_Kiet_Demo;
GO
USE FitLife_D_Kiet_Demo;
GO
-- Hợp đồng tối thiểu thay cho A, B và C trong bản demo độc lập.
CREATE TABLE dbo.CHI_NHANH(MaCN int PRIMARY KEY, SucChua int NOT NULL CHECK(SucChua>0));
CREATE TABLE dbo.NHAN_VIEN(MaNV int PRIMARY KEY, MaCNHienTai int REFERENCES dbo.CHI_NHANH);
CREATE TABLE dbo.LICH_SU_CONG_TAC(MaNV int REFERENCES dbo.NHAN_VIEN, MaCN int REFERENCES dbo.CHI_NHANH,
    NgayBatDau date, NgayKetThuc date, PRIMARY KEY(MaNV,NgayBatDau));
CREATE TABLE dbo.HOI_VIEN(MaHV int PRIMARY KEY,TongChiTieu bigint DEFAULT 0,DiemTichLuy bigint DEFAULT 0,Hang char(10) DEFAULT 'Silver');
CREATE TABLE dbo.HANG_MUC_CUNG_CAP(
    MaHM int IDENTITY PRIMARY KEY, TenSanPham nvarchar(150) NOT NULL, LoaiHangMuc nvarchar(30) NOT NULL,
    Gia bigint NOT NULL CHECK(Gia>0), ThoiHanThang int, SoBuoiBanDau int, DangKinhDoanh bit NOT NULL);
CREATE TABLE dbo.GOI_HOI_VIEN(MaGHV int IDENTITY PRIMARY KEY,MaHV int REFERENCES dbo.HOI_VIEN,
    MaHM int REFERENCES dbo.HANG_MUC_CUNG_CAP,NgayKichHoat date,NgayHetHan date,SoBuoiConLai int);
CREATE TABLE dbo.CHECK_IN(MaCI int IDENTITY PRIMARY KEY,MaCN int REFERENCES dbo.CHI_NHANH,
    ThoiGianVao datetime2 NOT NULL,ThoiGianRa datetime2);
INSERT dbo.CHI_NHANH VALUES(1,100),(2,80);
INSERT dbo.NHAN_VIEN VALUES(1,1),(2,2),(3,NULL);
INSERT dbo.LICH_SU_CONG_TAC VALUES(1,1,'20240101',NULL),(2,2,'20240101',NULL);
INSERT dbo.HOI_VIEN(MaHV) VALUES(1),(2);
INSERT dbo.HANG_MUC_CUNG_CAP VALUES
(N'Bình nước',N'Sản phẩm',85000,NULL,NULL,1),
(N'Thảm yoga',N'Sản phẩm',320000,NULL,NULL,1),
(N'Gym 1 tháng',N'Gym',550000,1,NULL,1),
(N'PT 3 tháng 8 buổi',N'PT',2400000,3,8,1);
GO
:r sql/01_tables_d.sql
GO
INSERT dbo.TON_KHO VALUES(1,1,60),(1,2,18),(2,1,25);
GO
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatDiemHang @MaHD bigint AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hv int,@tien bigint,@ngay date;
    SELECT @hv=MaHV,@tien=TongTien,@ngay=NgayLap FROM dbo.HOA_DON WHERE MaHD=@MaHD;
    INSERT dbo.GOI_HOI_VIEN
    SELECT @hv,h.MaHM,@ngay,CASE WHEN h.LoaiHangMuc IN(N'Spa',N'Vé lượt') THEN DATEADD(day,6,@ngay)
                 ELSE DATEADD(day,-1,DATEADD(month,h.ThoiHanThang,@ngay)) END,
           CASE WHEN h.LoaiHangMuc IN(N'Spa',N'Vé lượt') THEN 1 ELSE h.SoBuoiBanDau END
    FROM dbo.CHI_TIET_HOA_DON d JOIN dbo.HANG_MUC_CUNG_CAP h ON d.MaHM=h.MaHM
    CROSS APPLY GENERATE_SERIES(1,d.SoLuong) s
    WHERE d.MaHD=@MaHD AND h.LoaiHangMuc<>N'Sản phẩm';
    UPDATE dbo.HOI_VIEN SET TongChiTieu=TongChiTieu+@tien,DiemTichLuy=DiemTichLuy+@tien/100000,
        Hang=CASE WHEN TongChiTieu+@tien>=50000000 THEN 'Platinum'
                  WHEN TongChiTieu+@tien>=20000000 THEN 'Gold' ELSE 'Silver' END
    WHERE MaHV=@hv;
END;
GO
:r sql/02_procs_d.sql
GO
:r sql/03_reports_d.sql
GO
