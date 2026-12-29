# GĐ2 Module A — Kết quả đo chính thức

Issue #63. Đo ngày 29/12/2026 trên **SQL Server 2022 Express** (Docker, giới hạn 2 GB RAM), dữ liệu ghép bốn module dựng bằng [setup_demo.sql](../../../sql/setup_demo.sql): 700 nhân viên, 1.000 giai đoạn công tác, 24 khoảng mức hoa hồng và **73.900 lịch PT của bảng `LICH_HEN_PT` thật** (module C).

Bản đo trước đó của Nguyễn Phúc Hậu dùng lịch PT giả ([PR #95](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/pull/95)); ý tưởng chỉ mục bao phủ lấy từ bản đó.

## 1. Vấn đề 5: có lịch sử công tác thì hoa hồng mới đúng

Tháng 11/2026 có 60 PT đổi chi nhánh hoặc nghỉ việc. Cùng 3.780 buổi dạy, tính theo hai cách:

| Cách xác định chi nhánh | Tổng hoa hồng | |
|---|---|---|
| Chi nhánh hiện tại của PT (`NHAN_VIEN.MaCNHienTai`) | 385.740.000 đ | **sai** |
| Chi nhánh tại ngày dạy (`LICH_SU_CONG_TAC`) | **429.300.000 đ** | đúng |

Cách cũ gán sai chi nhánh cho 1.998 buổi và trả thiếu 43.560.000 đ. PT đã nghỉ việc bị tính 0 đồng, vì không còn chi nhánh hiện tại.

## 2. Hiệu năng

Mỗi truy vấn chạy 1 lần làm nóng, 7 lần lấy trung vị; thời gian đo ở phía gọi, khoảng 1 ms là đường truyền tới Docker. Kết quả trước và sau được đối chiếu bằng nhau. Số gốc: [ket-qua.txt](img/ket-qua.txt).

| Truy vấn | Phương án | Logical reads | Thời gian |
|---|---|---|---|
| Chi nhánh của 1 PT tại 1 ngày | Quét bảng | 6 | 0,95 ms |
| | Có `UNIQUE (MaNV, NgayBatDau)`, SQL Server vẫn chọn quét bảng | 6 | 1,29 ms |
| | **Thêm chỉ mục bao phủ** | **2** | 1,33 ms |
| Hoa hồng tháng của 1 PT | `UNIQUE` | 1.170 | 10,60 ms |
| | **Chỉ mục bao phủ** | **852** | 12,95 ms |
| Hoa hồng cả tháng 12, toàn hệ thống | `UNIQUE` | 793.400 | 1.210,52 ms |
| | **Chỉ mục bao phủ** | **567.120** | 1.036,60 ms |
| Nhân viên của 1 chi nhánh (KB-A3) | Quét bảng | 11 | 1,70 ms |
| | **`IX_A_NHAN_VIEN_ChiNhanh`** | **2** | 1,10 ms |

| Không có chỉ mục bao phủ | Có chỉ mục bao phủ |
|---|---|
| ![](img/A1-tra-2-unique-MaNV-NgayBatDau.png) | ![](img/A1-tra-3-index-bao-phu.png) |

## 3. Nhận xét

- **Tra một lần thì chỉ mục không nhanh hơn**, vì bảng lịch sử chỉ khoảng 1.000 dòng, nằm trong vài trang; chỉ có `UNIQUE` thì SQL Server còn bỏ qua nó và quét bảng, vì phải quay lại bảng lấy `MaCN`. Lợi ích nằm ở báo cáo cả tháng: mỗi buổi dạy phải tra một lần, hàng chục nghìn lần cộng lại.
- **Tạo `IX_A_LSCT_BaoPhu (MaNV, NgayBatDau) INCLUDE (MaCN, NgayKetThuc)`:** báo cáo cả tháng giảm 29% số trang và khoảng 14% thời gian. Bảng nhỏ, chỉ ghi khoảng 10 lần/tháng, nên chi phí duy trì không đáng kể.
- **Giữ `IX_A_NHAN_VIEN_ChiNhanh`** cho danh sách nhân viên theo chi nhánh; đổi lại job đồng bộ đầu ngày phải cập nhật thêm chỉ mục cho người vừa đổi chi nhánh.
- **Không phân vùng:** bốn bảng của A đều nhỏ.
- Báo cáo toàn hệ thống mất khoảng 1 giây. Với khoảng 24 lượt/tháng thì chấp nhận được; phần lớn chi phí là kiểm tra từng buổi để phát hiện dữ liệu bất thường.

## 4. Chạy lại

```powershell
powershell -ExecutionPolicy Bypass -File sql/benchmark/a_benchmark.ps1 -Server ".\SQLEXPRESS" -Database FitLife_Demo
```
