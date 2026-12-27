# GĐ2 Module D — Giải pháp và lý do chọn

Issue #58. Số đo trong [do-hieu-nang.md](do-hieu-nang.md).

## 1. Vấn đề 3: báo cáo doanh thu chậm

Script: [04_optimize_d.sql](../../../sql/04_optimize_d.sql).

| Giải pháp | Tác dụng | Cái giá |
|---|---|---|
| **Phân vùng `HOA_DON` theo tháng** (`pf_D_Ngay`, khóa clustered `(NgayLap, MaHD)`) | Báo cáo một tháng chỉ đọc phân vùng tháng đó | Khóa chính `MaHD` thành chỉ mục phụ; mốc tháng tạo sẵn tới 01/2029, sau đó phải thêm mốc |
| **Chỉ mục `IX_D_ChiNhanh (MaCN, NgayLap) INCLUDE (TongTien)`** | Tổng theo chi nhánh không phải đọc cả hóa đơn | Mỗi hóa đơn ghi thêm một dòng |
| **Bảng tổng hợp `d_TheoNgay`** (indexed view theo chi nhánh, ngày) | Doanh thu tháng của một chi nhánh chỉ còn khoảng 30 dòng | Mỗi hóa đơn cập nhật một dòng tổng; các hóa đơn cùng chi nhánh, cùng ngày phải chờ nhau ở dòng đó tới lúc `COMMIT` (đo được ~60 ms so với ~20 ms khi 8 quầy cùng gửi liên tục) |

**Vì sao indexed view, không dùng trigger hay job:** SQL Server tự cập nhật trong cùng giao dịch với hóa đơn nên số tổng không thể lệch và không cần viết thêm code. Job chạy theo giờ thì báo cáo trong ngày bị trễ.

**Vì sao vẫn cần phân vùng khi đã có bảng tổng hợp:** báo cáo theo hàng mục (gói bán chạy 6 tháng) cần chi tiết hóa đơn, bảng tổng hợp không có.

## 2. Thanh toán (`d_ThanhToan`)

- **Một giao dịch** cho hóa đơn, chi tiết, trừ kho, gói và điểm (gọi `sp_CapNhatDiemHang` của B). Lỗi ở đâu cũng hoàn tác hết.
- **Bấm hai lần không bán hai lần:** mỗi đơn có `MaYeuCau`; gửi lại thì trả hóa đơn cũ, cùng mã nhưng khác nội dung thì từ chối (so SHA-256).
- **Không bán quá tồn:** `UPDATE ... WHERE SoLuongTon >= SoLuong` kiểm tra và trừ trong một câu lệnh.

## 3. Lấp đầy theo giờ

`d_LapDay` đọc `CHECK_IN` của C. Phân vùng `CHECK_IN` thuộc C. **D đề nghị C tạo chỉ mục `CHECK_IN(MaCN, ThoiGianVao) INCLUDE (ThoiGianRa)`**.

Thủ tục chỉ xét phiên vào trong 24 giờ trước mỗi mốc. Job cuối ngày đóng mọi phiên (quyết định 22) nên kết quả không đổi, còn số trang giảm từ 8.534 (chỉ mục theo giờ ra) xuống 285. Nếu job của C ngừng chạy hơn một ngày thì phiên bị bỏ quên sẽ không được đếm.

## 4. Kiểm thử

[06_module_d.test.sql](../../../sql/tests/06_module_d.test.sql): 32 ca trên bảng và thủ tục thật của A, B. [07_dong_thoi_d.test.ps1](../../../sql/tests/07_dong_thoi_d.test.ps1): 8 quầy gửi 320 đơn khi chỉ còn 100 sản phẩm; bán đúng 100, 220 đơn báo hết hàng, không deadlock.
