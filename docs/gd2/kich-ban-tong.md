# #76 · Đề xuất chuỗi demo GĐ2

Theo [#84](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/84). Đã đối chiếu D1–D3 với [kịch bản của D](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/blob/636e2093cefd973c47a76c22839c5f3c309db6ca/docs/gd2/d/kich-ban.md). Đã đối chiếu [A](a/kich-ban.md) và [B](b/kich-ban.md). Dùng mã của từng module, chọn 10 kịch bản liên kết, để A3 và B3 làm truy vấn bổ sung. R là đọc, W là ghi. Tần suất là giả định nghiệp vụ.

| Bước | Kịch bản | Dữ liệu nối sang bước khác | Tần suất |
|---|---|---|---|
| 1 | B2 · Tra hội viên (R) | MaHV, gói hiện có, điểm và hạng ban đầu | 2.000/ngày |
| 2 | D1 · Thu tiền (RW) | MaHD, MaHV, chi tiết Gym, PT, sản phẩm và TongTien | 1.400/ngày |
| 3 | B1 · Cấp gói, cộng điểm (RW) | Hai MaGHV phân biệt. D1 chỉ commit sau B1 | 690 gói và 1.400 lần xét hạng/ngày |
| 4 | C1 · Quét cổng (RW) | Mã Gym tạo phiên tại MaCN, lưu mốc T trước khi ra | 25.000 vào, tối đa 25.000 ra/ngày |
| 5 | C2 · Tranh đặt PT (RW) | Mã PT gắn vào MaLH, giữ MaNV và NgayTap | 14.500 xem, 2.900 đặt/ngày |
| 6 | C3 · Hoàn thành lịch (RW) | MaLH trạng thái 2, gói giảm một buổi | 2.700 lịch/ngày |
| 7 | A2 · Điều chuyển PT (RW) | Cùng MaNV, thử lịch vướng rồi chuyển hợp lệ từ hôm sau | 10/tháng |
| 8 | A1 · Hoa hồng (R) | So hai buổi cùng PT ở hai chi nhánh trước/sau điều chuyển, dùng thêm lịch đã chuẩn bị | 24/tháng |
| 9 | D2 · Doanh thu (R) | Đối chiếu TongTien của MaHD theo kỳ và chi nhánh | 12/ngày |
| 10 | D3 · Lấp đầy (R) | Đếm phiên C1 tại T và tại đúng giờ ra | 12/ngày |

D1 và B1 cùng một giao dịch. Khi demo lại với lỗi ở B1, kiểm tra tồn kho, hóa đơn, gói và điểm đều không đổi. Với C1–C3 xem [kịch bản C](c/kich-ban.md).
