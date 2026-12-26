# GĐ2 Module D — Mẫu phân tích truy vấn

Bổ sung cho [kich-ban.md](kich-ban.md) (kịch bản và ma trận R/W), issue #54. Tần suất theo [GĐ1](../../gd1/d/bang-tan-suat.md).

| Truy vấn | Bảng | Điều kiện lọc | Cột trả về | Tần suất | Nhận xét |
|---|---|---|---|---|---|
| Chống gửi trùng (`d_ThanhToan`) | HOA_DON | `MaYeuCau` (=) | `MaHD`, `DauVanTay` | ~1.400/ngày | `UNIQUE(MaYeuCau)` đã đủ |
| Trừ kho (`d_ThanhToan`) | TON_KHO | `MaCN` (=), `MaHM` (=), `SoLuongTon` ≥ số mua | Ghi `SoLuongTon` | ~750/ngày | Khóa chính `(MaCN, MaHM)`; điều kiện nằm ngay trong `UPDATE` nên không bán âm |
| Tổng doanh thu (`d_DoanhThu`, `d_DoanhThuTheoKy`) | HOA_DON | `MaCN` (=), `NgayLap` (khoảng) | `SUM(TongTien)` | 12/ngày + ~1/tuần toàn hệ thống | Đọc nhiều dòng để ra ít số: ứng viên bảng tổng hợp theo ngày |
| Doanh thu theo hàng mục (`d_DoanhThu`) | HOA_DON, CHI_TIET_HOA_DON, HANG_MUC_CUNG_CAP | `NgayLap` (khoảng), có thể thêm `MaCN`, `LoaiHangMuc` | `SUM(SoLuong)`, `SUM(SoLuong × DonGia)` | 12/ngày | Bảng tổng hợp không có hàng mục nên vẫn đọc chi tiết; phân vùng giúp chỉ đọc các tháng cần |
| Tra cứu hóa đơn (`d_HoaDon`) | HOA_DON | Tùy chọn: mã, hội viên, nhân viên, chi nhánh, ngày | 100 hóa đơn mới nhất | ~300/ngày | Dùng `OPTION(RECOMPILE)` vì mỗi lần lọc theo cột khác nhau. Lọc chỉ theo hội viên thì phải quét |
| Lấp đầy (`d_LapDay`) | CHECK_IN (C), CHI_NHANH | `MaCN` (=), `ThoiGianVao` ≤ T, `ThoiGianRa` rỗng hoặc > T | Số người tại 24 mốc giờ | ~12/ngày | Hai điều kiện khoảng trên hai cột khác nhau, một chỉ mục chỉ thu hẹp được một cột |
| Xem tồn kho (`d_DanhMuc`) | TON_KHO, HANG_MUC_CUNG_CAP | Không | Tồn theo chi nhánh | ~100/ngày | 1.800 dòng, không cần chỉ mục thêm |

`HOA_DON` vừa ghi thường xuyên vừa bị báo cáo đọc nhiều, nên mỗi chỉ mục thêm vào đều phải đổi bằng chi phí ở ~1.400 lần thanh toán/ngày.
