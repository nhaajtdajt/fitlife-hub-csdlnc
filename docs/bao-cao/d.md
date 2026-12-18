# Module D · Sản phẩm, hóa đơn và báo cáo

Phạm Anh Kiệt · MSSV 24120197 · Nhóm 6 · Giai đoạn 2

## Phân tích vấn đề 3

Khi nhật ký vượt 300.000 dòng/tháng, báo cáo có thể phải quét nhiều phiên lịch sử cho từng mốc giờ. Doanh thu cần cộng tiền sau giảm giá đúng một lần trên mỗi hóa đơn. D1 ghi thường xuyên, D2 và D3 ít lần hơn nhưng đọc nhiều dữ liệu. [Kịch bản, ma trận R/W và mẫu truy vấn](../gd2/d/kich-ban.md) mô tả đầu vào, điều kiện lọc, kết quả và tần suất.

## Thiết kế vật lý

Các cột dưới đây đều bắt buộc. Mã dùng int cho khóa liên module, bigint cho hóa đơn và chi tiết. Tiền dùng bigint theo đồng nguyên để cộng chính xác. [DDL](../../sql/01_tables_d.sql)

| Quan hệ | Thuộc tính và kiểu | Bảo toàn dữ liệu |
|---|---|---|
| TON_KHO | MaCN, MaHM, SoLuongTon kiểu int | PK (MaCN, MaHM), FK tới chi nhánh và danh mục, tồn ≥ 0, trigger kiểm tra loại và ngừng bán |
| HOA_DON | MaHD bigint identity, MaHV/MaNV/MaCN int, NgayLap datetime2(3), GiamGia/TongTien bigint, HinhThucThanhToan nvarchar(20) | PK toàn cục MaHD, 3 FK, tiền ≥ 0, Tiền mặt/VNPay/Thẻ |
| HOA_DON · gửi lại | MaYeuCau uniqueidentifier, DauVanTay binary(32) | UNIQUE mã yêu cầu, so sánh nội dung trước khi trả kết quả cũ |
| CHI_TIET_HOA_DON | MaCTHD bigint identity, MaHD bigint, MaHM/SoLuong int, DonGia bigint | PK MaCTHD, hai FK, UNIQUE (MaHD, MaHM), lượng và giá dương |

R06 và R23–R27 được thực thi bằng miền dữ liệu, khóa, trigger và thủ tục trong một giao dịch với XACT_ABORT. Vai trò fitlife_d có quyền gọi thủ tục và bị chặn DML trực tiếp trên ba bảng. Tài khoản quản trị dùng để nạp dữ liệu và đo. Cần dùng tài khoản ứng dụng thuộc vai trò này khi tích hợp. B sở hữu bảng danh mục và phải giữ ổn định loại hàng mục. D chỉ quản lý dòng Sản phẩm.

[Thủ tục nghiệp vụ](../../sql/02_procs_d.sql) gọi B sau khi đã lưu chi tiết và trừ kho. Lỗi từ B làm hủy giao dịch. [Thủ tục báo cáo](../../sql/03_reports_d.sql) cung cấp đầu đơn, biên nhận, thực thu, số lượng bán, giá trị trước giảm giá và lấp đầy. Màn hình kho hiển thị cả dòng hết hàng còn mở bán.

## Giải pháp và kết quả đo

SQL Server 2025 Developer, cơ sở dữ liệu demo riêng. Dữ liệu lịch sử tổng hợp gồm 500.000 hóa đơn, 500.000 dòng chi tiết, 330.000 phiên từ tháng 9 qua tháng 10/2025. Mỗi đơn lịch sử có một dòng 85.000 đồng và giảm 5.000 đồng. Mẫu này phục vụ phép đo đọc. Kiểm thử giao dịch dùng đơn nhiều dòng riêng. [Script đo](../../sql/demo/d_benchmark.ps1) bật STATISTICS IO, TIME và XML, giữ nguyên dữ liệu và tham số, kiểm tra kết quả từng phương án.

| Phép đo tại chi nhánh 1 | Logical reads bảng chính | CPU ms | Elapsed ms | Plan và log |
|---|---:|---:|---:|---|
| D2 tháng 10/2025 · bảng gốc | 7.576 | 93 | 29 | [Plan](../gd2/d/img/D2-base.sqlplan) · [IO](../gd2/d/img/D2-base.txt) |
| D2 · partition + index | 127 | 16 | 8 | [Plan](../gd2/d/img/D2-index.sqlplan) · [IO](../gd2/d/img/D2-index.txt) |
| D2 · indexed view | 2 | 0 | 1 | [Plan](../gd2/d/img/D2-view.sqlplan) · [IO](../gd2/d/img/D2-view.txt) |
| D3 ngày 01/10/2025 · bảng gốc | 10.824 | 3.405 | 549 | [Plan](../gd2/d/img/D3-base.sqlplan) · [IO](../gd2/d/img/D3-base.txt) |
| D3 · index trên dữ liệu mô phỏng C | 285 | 15 | 7 | [Plan](../gd2/d/img/D3-index.sqlplan) · [IO](../gd2/d/img/D3-index.txt) |

D3 ban đầu còn có 3.172.256 lượt đọc logic Worktable. CPU cộng dồn nhiều luồng có thể vượt thời gian thực. Giá trị 0 ms theo độ phân giải của SQL Server. Đây là một lượt đo từng phương án, cache ấm, không bao gồm HTTP, truy vấn hàng bán chạy hay dựng giao diện. Chưa tái hiện mức trên một phút của đề.

[Thiết kế tối ưu](../../sql/04_optimize_d.sql) dùng RANGE RIGHT theo tháng, clustered index (NgayLap, MaHD), giữ PK nonclustered trên MaHD để chi tiết vẫn tham chiếu duy nhất. Các biên tháng từ 01/2025 đến 01/2029, sau đó cần thêm biên mới. Chỉ mục (MaCN, NgayLap) bao phủ TongTien. Plan thực tế vẫn truy cập 50 phân vùng, nên số đo gộp chưa chứng minh lợi ích riêng của partition. PK toàn cục làm việc chuyển phân vùng bằng SWITCH phức tạp hơn.

Indexed view tổng hợp theo ngày và chi nhánh chỉ đọc 31 dòng cho tháng mẫu. SQL Server cập nhật cùng giao dịch, tăng chi phí ghi và có thể gây tranh chấp trên dòng tổng của ngày. Dùng view cho thực thu và bảng chi tiết cho xếp hạng. D3 đọc trực tiếp với index (MaCN, ThoiGianRa) INCLUDE (ThoiGianVao) trên bản mẫu C. Cần thống nhất index với C khi ghép. Tổng hợp sẵn từng giờ đòi hỏi tính lại khi đóng phiên muộn. Đọc trực tiếp giữ được phiên mở và phiên qua tháng. Tất cả 24 mốc và tổng doanh thu đều khớp trước và sau tối ưu.

![Plan D2 từ XML của SQL Server](../gd2/d/img/D2-view.png)
![Plan D3 từ XML của SQL Server](../gd2/d/img/D3-index.png)

## Kiểm thử và đánh giá phần việc

[Kiểm thử HTTP với SQL Server](../../app/test/d.test.js) xác nhận thanh toán hỗn hợp, tạo hai gói, điểm sau giảm giá, gửi lại, thay đổi giá, tranh sản phẩm cuối và rollback khi B lỗi. Chrome đã chạy luồng lập đơn, tra cứu và lọc báo cáo. [Cách chạy demo](../gd2/d/README.md)

Phần D đã chạy độc lập trên SQL Server với hợp đồng mẫu A/B/C. Chưa đo tải tích hợp, chưa đối chiếu chữ ký thủ tục của B với bản chính thức. Phần đánh giá cá nhân dựa trên phạm vi đã kiểm chứng này. Việc ghép và đánh giá toàn nhóm cần báo cáo A, B, C và kết quả demo chung.
