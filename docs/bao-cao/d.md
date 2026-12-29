# Module D · Sản phẩm, hóa đơn và báo cáo

**Phạm Anh Kiệt · 24120197** — Giai đoạn 2

## Phân tích

Module D giải **vấn đề 3**: báo cáo doanh thu và lấp đầy chậm khi dữ liệu lớn. Ba [kịch bản](../gd2/d/kich-ban.md): lập hóa đơn (1.400 lần/ngày), doanh thu tháng (12 lần/ngày), lấp đầy theo giờ (12 lần/ngày). [Phân tích truy vấn](../gd2/d/phan-tich-truy-van.md).

## Thiết kế và cài đặt

- `HOA_DON` phân vùng theo tháng, chỉ mục `(MaCN, NgayLap)`, và bảng tổng hợp `d_TheoNgay` (indexed view) theo chi nhánh và ngày. SQL Server tự cập nhật bảng tổng hợp trong cùng giao dịch nên không bị lệch.
- `d_ThanhToan` ghi hóa đơn, trừ kho, gọi module B trong một giao dịch. Mỗi đơn có mã yêu cầu nên bấm hai lần không bán hai lần. Câu lệnh trừ kho kiểm tra tồn ngay khi ghi nên không bán quá số hàng.
- `d_LapDay` chỉ xét phiên vào trong 24 giờ trước mỗi mốc, dựa trên việc job cuối ngày luôn đóng hết phiên.

[Giải pháp và lý do](../gd2/d/giai-phap.md)

## Đánh giá

| Doanh thu tháng của một chi nhánh | Trang phải đọc | Thời gian |
|---|---|---|
| Bảng gốc | 7.356 | 33,4 ms |
| + Phân vùng | 667 | 7,9 ms |
| + Chỉ mục | 53 | 1,9 ms |
| **Bảng tổng hợp** | **2** | **1,4 ms** |

Lấp đầy 24 mốc giờ: từ 278.427 trang (519 ms) còn 285 trang (20 ms). Khi 8 quầy tranh 100 sản phẩm cuối, bán đúng 100. [Số đo đầy đủ](../gd2/d/do-hieu-nang.md).

## Hạn chế

Khi 8 quầy cùng một chi nhánh thanh toán liên tục, mỗi đơn mất ~60 ms thay vì ~20 ms do cùng sửa một dòng tổng. Với tải của hệ thống thì chấp nhận được. Phép đo lấp đầy dùng 1,5 triệu lượt check-in mô phỏng.
