# Module B · Hội viên, gói dịch vụ và điểm/hạng

**Trương Nhật Đạt · 23120231** — Giai đoạn 2

## Phân tích

Module B giải **vấn đề 4**: mỗi lần thanh toán, hệ thống cộng lại các hóa đơn cũ để xét hạng, làm chậm in hóa đơn. Hệ thống có khoảng 1.400 hóa đơn/ngày trên bảng hơn 500.000 dòng/năm. Ba [kịch bản](../gd2/b/kich-ban.md): thanh toán (ghi, 1.400 lần/ngày), tra cứu hội viên (đọc, 2.000 lần/ngày), phân bổ hạng (đọc, 1 lần/tuần).

## Thiết kế

- `HOI_VIEN` lưu sẵn `TongChiTieu`, `DiemTichLuy`, `Hang`. Đây là dư thừa có chủ ý: bảng không đạt 3NF vì `TongChiTieu → Hang`, đổi lại thanh toán chỉ sửa một dòng.
- Hạng theo chi tiêu trong **năm dương lịch**. `CHECK` buộc hạng luôn khớp chi tiêu.
- `GOI_HOI_VIEN` mỗi dòng là một gói đã mua và một mã QR; ngày hết hạn và số buổi được chụp lại lúc mua.

[Thiết kế vật lý](../gd2/b/thiet-ke-vat-ly.md) · [Ma trận tham chiếu](../gd2/b/ma-tran-tham-chieu.md) · [Phân tích truy vấn](../gd2/b/phan-tich-truy-van.md)

## Cài đặt

- `sp_CapNhatDiemHang` chạy trong giao dịch thanh toán của module D: tạo gói, cộng chi tiêu, cộng điểm, xét hạng. Lỗi ở đâu thì hoàn tác cả hóa đơn.
- `b_ResetHangDauNam` tính lại từ hóa đơn năm mới, chia lô 2.000 hội viên, chạy trễ hay chạy lại đều đúng.
- Một chỉ mục `(MaHV, NgayHetHan)` cho tra cứu gói. Hai chỉ mục khác đã thử nhưng không tạo vì truy vấn cần chúng quá hiếm ([lý do](../gd2/b/giai-phap.md)).
- Web: hội viên, mua gói, điểm và hạng, danh mục gói, chăm sóc hội viên.

## Đánh giá

| | Cộng lại hóa đơn | Cộng dồn |
|---|---|---|
| Trang phải đọc để xét hạng | 7.421 | **3** |
| Thanh toán, 1 quầy | 39,0 ms | **9,5 ms** |
| 8 quầy cùng lúc, 200 hóa đơn | 174 hỏng vì deadlock | **0 hỏng** |

Thêm chỉ mục cho cách cũ cũng đạt thời gian tương đương (9,9 ms). Nhóm chọn cộng dồn vì không phải thêm chỉ mục vào bảng ghi nhiều nhất, chi phí không tăng theo số hóa đơn, và cột hạng dùng lại được cho tra cứu và thống kê. [Số đo đầy đủ](../gd2/b/do-hieu-nang.md).

## Hạn chế

Số lưu sẵn có thể lệch nếu ai đó sửa thẳng dữ liệu; được giảm bằng `CHECK`, phân quyền chỉ gọi thủ tục và job tính lại. Phân bổ hạng của dữ liệu mẫu là khoảng 91/6/3, không phải 70/25/5 như giả định ở GĐ1, vì doanh thu mẫu không đủ để 30% hội viên tiêu trên 20 triệu.
