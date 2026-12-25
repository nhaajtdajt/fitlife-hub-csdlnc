# GĐ2 Module B — Kịch bản hội viên, gói và điểm/hạng

Bước 2.1, issue #48. Nghiệp vụ theo [quy trình B](../../gd1/b/quy-trinh.md), tần suất theo [bảng tần suất B](../../gd1/b/bang-tan-suat.md). Tần suất là giả định của nhóm, không phải số đo.

| Mã | Kịch bản | Loại | Tần suất | Mức độ |
|---|---|---|---|---|
| KB-B1 | Thanh toán: tạo gói, cộng điểm, xét hạng | Đọc + ghi | ~1.400 hóa đơn/ngày, tạo ~690 gói/ngày | Cao |
| KB-B2 | Tra cứu hội viên, hạng và gói còn hiệu lực | Đọc | ~2.000 lần/ngày | Cao |
| KB-B3 | Thống kê phân bổ hạng | Đọc | ~1 lần/tuần | Thấp |

Chuỗi liên quan: lễ tân tra cứu hội viên (**B2**) → D lập hóa đơn, B tạo gói và cộng điểm (**B1**) → hội viên dùng `MaGHV` để check-in hoặc đặt PT (C) → ban giám đốc xem phân bổ hạng (**B3**).

## KB-B1 — Thanh toán: tạo gói, cộng điểm, xét hạng

| Thành phần | Nội dung |
|---|---|
| Người dùng | Lễ tân hoặc nhân viên bán hàng, qua màn hình thanh toán của D |
| Vấn đề giải quyết | Vấn đề 4: mỗi lần thanh toán lại cộng các hóa đơn cũ để xét hạng, làm chậm in hóa đơn |
| Đầu vào | `@MaHD` của hóa đơn vừa ghi |
| Đầu ra | Trả về 0; n gói mới cho dòng gói có số lượng n; hội viên có chi tiêu, điểm, hạng mới |
| Thủ tục | `d_ThanhToan` (D) gọi `sp_CapNhatDiemHang` (B) trong cùng giao dịch |

Luồng xử lý:
1. D khóa dòng hội viên, kiểm tra giỏ hàng, ghi `HOA_DON`, `CHI_TIET_HOA_DON`, trừ tồn kho.
2. D gọi `sp_CapNhatDiemHang @MaHD`.
3. B đọc `MaHV`, `TongTien`, `NgayLap` và các dòng gói; thêm `GOI_HOI_VIEN` theo R12, R13. Sản phẩm không tạo gói.
4. B sửa một dòng `HOI_VIEN`: cộng `TongChiTieu`, cộng điểm `TongTien / 100.000` (bỏ phần lẻ), xét `Hang`.
5. D `COMMIT`. Lỗi ở bất kỳ bước nào thì hoàn tác cả hóa đơn, gói và điểm.

Ví dụ: chị Lan đã tiêu 18.000.000 trong năm, hạng Silver, có 180 điểm. Ngày 24/12/2026 mua 1 gói Gym 3 tháng (2.400.000) và 2 vé Spa (300.000/vé), tổng 3.000.000.

| | Trước | Sau |
|---|---|---|
| `TongChiTieu` | 18.000.000 | 21.000.000 |
| `DiemTichLuy` | 180 | 210 |
| `Hang` | Silver | Gold |
| `GOI_HOI_VIEN` | | thêm 3 dòng: Gym đến 23/03/2027; 2 vé Spa đến 30/12/2026, mỗi vé 1 buổi |

Ngoại lệ: gửi lại cùng `MaYeuCau` thì D trả hóa đơn cũ, không gọi B lần nữa; hóa đơn lập ngay trước nửa đêm 31/12 nhưng xử lý sang năm mới vẫn có điểm, không cộng vào chi tiêu năm mới.

## KB-B2 — Tra cứu hội viên, hạng và gói còn hiệu lực

| Thành phần | Nội dung |
|---|---|
| Người dùng | Lễ tân; hội viên xem của mình |
| Đầu vào | Đúng một trong ba: mã hội viên, số điện thoại, CCCD |
| Đầu ra | Thông tin, chi tiêu trong năm, điểm, hạng; danh sách gói còn hiệu lực (gói sắp hết hạn trước) |
| Thủ tục | `b_TraCuuHoiVien` |

Luồng xử lý: tìm `MaHV` theo khóa duy nhất → đọc hội viên và tên chi nhánh → đọc các gói có `NgayHetHan` từ hôm nay trở đi và còn buổi. Không có hội viên thì hai kết quả đều rỗng.

## KB-B3 — Thống kê phân bổ hạng

| Thành phần | Nội dung |
|---|---|
| Người dùng | Ban giám đốc |
| Đầu vào | Không |
| Đầu ra | Ba dòng Silver, Gold, Platinum: số hội viên và tỷ lệ %; hạng không có ai vẫn hiện số 0 |
| Thủ tục | `b_ThongKeHang` |

Đọc cột `Hang` đã lưu sẵn nên không đụng tới `HOA_DON`. Kết quả đúng vì KB-B1 cập nhật hạng ngay khi thanh toán và job đầu năm tính lại.
