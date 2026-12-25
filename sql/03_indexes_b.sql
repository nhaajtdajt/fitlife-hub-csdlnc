-- Task #56: GĐ2 Module B - chỉ mục. Lý do và số đo: docs/gd2/b/giai-phap.md, docs/gd2/b/do-hieu-nang.md.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
-- KB-B2 (~2.000 lần/ngày) và C đặt lịch PT (~2.900 lần/ngày) đều đọc gói theo hội viên.
CREATE INDEX IX_B_GOI_HOI_VIEN_HoiVien ON dbo.GOI_HOI_VIEN (MaHV, NgayHetHan)
    INCLUDE (MaHM, NgayKichHoat, SoBuoiConLai);
GO
