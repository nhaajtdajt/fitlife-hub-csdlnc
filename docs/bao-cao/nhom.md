# FitLife Hub · Báo cáo giai đoạn 2

CSC12002 Cơ sở dữ liệu nâng cao · Đồ án 2627.ADB.01 · Nhóm 6

| Module | Thành viên | MSSV |
|---|---|---|
| A. Chi nhánh và nhân sự | Nguyễn Phúc Hậu | 23120252 |
| B. Hội viên, gói và hạng | Trương Nhật Đạt | 23120231 |
| C. Check-in và lịch PT | Ngô Gia An | 23120205 |
| D. Bán hàng và báo cáo | Phạm Anh Kiệt | 24120197 |

## Năm vấn đề của đề và kết quả

| Vấn đề | Giải pháp | Trước | Sau |
|---|---|---|---|
| 1. Nghẽn check-in | Tra gói theo khóa chính, indexed view quyền vào cổng, phân vùng nhật ký theo tháng | | 10.001 mã gom 6 lô: tra quyền lâu nhất 37,8 ms, chưa gồm ghi lượt vào |
| 2. Trùng lịch PT | Chỉ mục duy nhất trên PT, ngày, giờ của lịch chưa hủy | Hai người cùng đặt đều thành công | Đúng một người đặt được |
| 3. Báo cáo chậm | Phân vùng, chỉ mục, bảng tổng hợp doanh thu | 7.356 trang | 2 trang |
| 4. Tính lại hạng | Lưu sẵn chi tiêu, điểm, hạng và cộng dồn | 39,0 ms mỗi lần thanh toán | 9,5 ms |
| 5. Hoa hồng sai | Lịch sử công tác theo khoảng ngày | Sai 1.998/3.780 buổi, thiếu 43,56 triệu đồng | Đúng |

Mỗi trang là 8 KB SQL Server phải đọc. Số đo lấy trên SQL Server 2022; điều kiện đo ghi trong báo cáo từng module.

## Hệ thống

SQL Server 2022 với 13 bảng, thủ tục riêng cho từng module; web React gọi API Express, API chỉ gọi thủ tục có tham số, không dùng ORM. Tài khoản của web không có quyền đọc hay ghi thẳng vào bảng.

Các module nối với nhau ở ba chỗ quan trọng:

- **Thanh toán (D và B):** hóa đơn, trừ kho, tạo gói, cộng điểm nằm trong một giao dịch.
- **Đặt lịch và điều chuyển (C và A):** cùng khóa theo mã PT, nên không thể vừa nhận lịch vừa chuyển chi nhánh.
- **Check-in và báo cáo (C và D):** job cuối ngày đóng hết phiên, nhờ đó báo cáo lấp đầy chỉ cần đọc một ngày.

## Kịch bản

[Mười kịch bản](../gd2/kich-ban-tong.md) nối thành một chuỗi: tra hội viên, thu tiền, cấp gói và cộng điểm, quét cổng, tranh lịch PT, hoàn thành buổi tập, điều chuyển PT, tính hoa hồng, xem doanh thu, xem lấp đầy. Chuỗi này chạy tự động trong [kich-ban.test.js](../../app/test/kich-ban.test.js) và chạy tay được trên [web](../../app/README.md).

## Kiểm thử

| Phạm vi | Số ca |
|---|---|
| Module A: bảng, thủ tục, dữ liệu | 25 + 69 + 21 + 19 |
| Module B, ghép thanh toán thật | 44 |
| Module C: chức năng, tranh chấp, job | bộ `run.py` + 10 ca hồi quy |
| Module D, có 8 quầy tranh hàng | 32 + 1 |
| Mười kịch bản qua API | 11 |

## Phân công thực tế

| Thành viên | Đã làm trong GĐ2 (theo lịch sử GitHub) |
|---|---|
| Nguyễn Phúc Hậu | Bảng, thủ tục hoa hồng và điều chuyển, giao thức khóa, dữ liệu mẫu, tài liệu và bản đo thử của module A |
| Trương Nhật Đạt | Module B; ghép bốn module; thủ tục quản lý và số đo chính thức của module A; dữ liệu, kiểm thử, số đo 12 chi nhánh của module D; web |
| Ngô Gia An | Module C, bộ cài chung, chuỗi kịch bản |
| Phạm Anh Kiệt | Bảng, thủ tục thanh toán, kho, báo cáo, phân vùng, kịch bản và số đo ban đầu của module D |

**Cần nhóm điền trước khi nộp:** mỗi người tự đánh giá phần mình; cả nhóm thống nhất mức đóng góp.
