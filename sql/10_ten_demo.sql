-- Đổi tên và số điện thoại mô phỏng của module A thành dạng dễ đọc khi demo. Tên và địa chỉ đều do nhóm tự đặt.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
UPDATE c SET TenCN = v.Ten, DiaChi = v.DiaChi, SDT = CONCAT('028700', RIGHT(CONCAT('0000', c.MaCN), 4))
FROM dbo.CHI_NHANH AS c JOIN (VALUES
    (1, N'FitLife Bến Thành', N'Quận 1, TP. Hồ Chí Minh'), (2, N'FitLife Thảo Điền', N'TP. Thủ Đức, TP. Hồ Chí Minh'),
    (3, N'FitLife Phú Mỹ Hưng', N'Quận 7, TP. Hồ Chí Minh'), (4, N'FitLife Gò Vấp', N'Quận Gò Vấp, TP. Hồ Chí Minh'),
    (5, N'FitLife Tân Bình', N'Quận Tân Bình, TP. Hồ Chí Minh'), (6, N'FitLife Hoàn Kiếm', N'Quận Hoàn Kiếm, Hà Nội'),
    (7, N'FitLife Cầu Giấy', N'Quận Cầu Giấy, Hà Nội'), (8, N'FitLife Tây Hồ', N'Quận Tây Hồ, Hà Nội'),
    (9, N'FitLife Hải Châu', N'Quận Hải Châu, Đà Nẵng'), (10, N'FitLife Ninh Kiều', N'Quận Ninh Kiều, Cần Thơ'),
    (11, N'FitLife Biên Hòa', N'TP. Biên Hòa, Đồng Nai'), (12, N'FitLife Ngô Quyền', N'Quận Ngô Quyền, Hải Phòng')) AS v (MaCN, Ten, DiaChi) ON v.MaCN = c.MaCN;
UPDATE n SET SDT = CONCAT('08', RIGHT(CONCAT('0000000', CONVERT(BIGINT, n.MaNV) * 7919 % 100000000), 8)),
    HoTen = CONCAT(CHOOSE(1 + r.x % 10, N'Nguyễn', N'Trần', N'Lê', N'Phạm', N'Hoàng', N'Huỳnh', N'Phan', N'Võ', N'Đỗ', N'Bùi'), N' ',
                   CHOOSE(1 + r.x / 10 % 8, N'Quốc', N'Thị', N'Minh', N'Ngọc', N'Thanh', N'Đức', N'Hoài', N'Anh'), N' ',
                   CHOOSE(1 + r.x / 80 % 14, N'Tuấn', N'Bảo', N'Chi', N'Duy', N'Hạnh', N'Huy', N'Khoa', N'Long', N'Mai', N'Nhi', N'Phong', N'Quân', N'Thảo', N'Vy'))
FROM dbo.NHAN_VIEN AS n CROSS APPLY (SELECT ABS(CONVERT(BIGINT, CHECKSUM(HASHBYTES('MD5', CONCAT('nv', n.MaNV))))) AS x) AS r;
COMMIT;
GO
