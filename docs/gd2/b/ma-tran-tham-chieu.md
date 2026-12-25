# GĐ2 Module B — Ma trận tham chiếu truy vấn

Bước 2.2, issue #52. R = đọc, I = thêm, U = sửa. Tần suất là lượt nghiệp vụ/ngày toàn hệ thống theo [bảng tần suất](../../gd1/b/bang-tan-suat.md); không cộng các hàng thành tổng.

| Truy vấn | Tần suất | HOI_VIEN | HANG_MUC_ CUNG_CAP | GOI_HOI_ VIEN | HOA_DON (D) | CHI_TIET_ HOA_DON (D) | Bảng khác |
|---|---|---|---|---|---|---|---|
| **KB-B1** `sp_CapNhatDiemHang` | ~1.400 | U | R | I (~690 dòng) | R | R | |
| **KB-B2** `b_TraCuuHoiVien` | ~2.000 | R | R | R | | | CHI_NHANH R |
| **KB-B3** `b_ThongKeHang` | ~1/tuần | R (cả bảng) | | | | | |
| `b_DanhMucGoi` | ~1.000 | | R | | | | |
| `b_DangKyHoiVien` | ~50 | R, I | | | | | NHAN_VIEN R |
| `b_CapNhatHoiVien` | ~20 | R, U | | | | | |
| `b_LichSuDiem` | ~50 | | | | R | | |
| `b_SapHetHan` | 12 | R | R | R | | | |
| `b_LauChuaQuayLai` | 12 | R | R | R | | | CHECK_IN R (C) |
| `b_ThemGoi`, `b_SuaGoi` | ~5/tháng | | I, U | | | | |
| `b_ResetHangDauNam` | 1/năm | R, U (cả bảng) | | | R (năm mới) | | |
| Quét cổng (C) | ~25.000 | | R | R, U (~230) | | | CHECK_IN I (C) |
| Đặt lịch PT (C) | ~2.900 | | R | R | | | LICH_HEN_PT R, I (C) |
| Job tới giờ tập (C) | ~2.700 | | | U | | | LICH_HEN_PT U (C) |

## Nhận xét

- **`GOI_HOI_VIEN` nóng nhất:** ~30.000 lượt đọc/ngày so với ~3.600 dòng ghi. Đọc có hai kiểu: theo `MaGHV` (quét cổng, đã có khóa chính) và theo `MaHV` (tra cứu ~2.000, đặt PT ~2.900). Kiểu thứ hai chưa có đường truy cập nên là ứng viên chỉ mục.
- **`HOI_VIEN`** ghi ~1.400 lượt/ngày, mỗi lượt một dòng theo khóa chính. Thêm chỉ mục chứa `TongChiTieu` hoặc `Hang` sẽ làm chính KB-B1 phải ghi thêm.
- **`HOA_DON`** là bảng lớn nhất (~511.000 dòng/năm). KB-B1 chỉ được đọc đúng hóa đơn vừa lập; đọc lại hóa đơn cũ là nguyên nhân của vấn đề 4.
- **`HANG_MUC_CUNG_CAP`** đọc nhiều nhưng chỉ khoảng 180 dòng, không cần chỉ mục ngoài khóa chính.
