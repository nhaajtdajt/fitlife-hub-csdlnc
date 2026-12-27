# GĐ2 Module D — Dữ liệu và đo hiệu năng

Issue #62, #66. Đo ngày 26/12/2026 trên **SQL Server 2022 Express** trong Docker (giới hạn 2 GB RAM), máy i5-12500H, 8 GB RAM.

## 1. Dữ liệu

| Bảng | Số dòng | Script |
|---|---|---|
| Sản phẩm trong `HANG_MUC_CUNG_CAP` | 150 | [06_seed_d.sql](../../../sql/06_seed_d.sql) |
| `TON_KHO` | 1.800 (150 × 12) | như trên |
| `HOA_DON` | 511.000, 12 chi nhánh, 365 ngày | [07_seed_hoa_don_b.sql](../../../sql/07_seed_hoa_don_b.sql), sinh từ gói của B |
| `CHI_TIET_HOA_DON` | 525.600 | như trên |
| `CHECK_IN` **giả** | 1.500.000 (60 ngày) | [d_mock_check_in.sql](../../../sql/benchmark/d_mock_check_in.sql), chờ dữ liệu thật của C |

[05_seed_b.test.sql](../../../sql/tests/05_seed_b.test.sql) kiểm tra khóa ngoại và R11–R13, R23, R25: 0 lỗi.

## 2. Doanh thu tháng của một chi nhánh

Mỗi bước thêm một giải pháp vào bước trước. Kết quả các bước giống nhau.

| Bước | Logical reads | Thời gian |
|---|---|---|
| 1. Bảng gốc | 7.356 | 33,43 ms |
| 2. + Phân vùng theo tháng | 667 | 7,93 ms |
| 3. + Chỉ mục `(MaCN, NgayLap)` | 53 | 1,94 ms |
| **4. Bảng tổng hợp `d_TheoNgay`** | **2** | **1,38 ms** |

| Bảng gốc | Bảng tổng hợp |
|---|---|
| ![](img/D2-1-bang-goc.png) | ![](img/D2-4-bang-tong-hop.png) |

- Phân vùng giảm ~11 lần: chỉ đọc 1 trong 12 tháng.
- Từ bước 3 sang 4, số trang giảm nhiều nhưng thời gian chỉ bớt ~0,6 ms; ~1 ms là đường truyền tới Docker. Với một tháng của một chi nhánh, chỉ mục đã đủ nhanh; bảng tổng hợp có lợi hơn khi xem cả năm hoặc cả 12 chi nhánh.
- Doanh thu theo hàng mục 6 tháng, toàn hệ thống: 272,75 ms. Bảng tổng hợp không giúp được vì phải đọc chi tiết hóa đơn; với ~12 lần/ngày thì chấp nhận.

## 3. Cái giá ở lúc thanh toán

Một quầy: 12,56 ms trước và 11,49 ms sau khi có đủ phân vùng, chỉ mục, bảng tổng hợp. Chênh lệch là nhiễu, không thấy chậm đi.

Tám quầy gửi liên tục, mỗi trường hợp 400 hóa đơn × 2 lượt ([ket-qua-dong-thoi.txt](img/ket-qua-dong-thoi.txt), script [d_dong_thoi.ps1](../../../sql/benchmark/d_dong_thoi.ps1)):

| | Cùng một chi nhánh | 8 chi nhánh khác nhau |
|---|---|---|
| Có bảng tổng hợp | **58–61 ms** (127–135 hóa đơn/giây) | 19–24 ms |
| Không có | 19–22 ms (340–374 hóa đơn/giây) | 18–21 ms |

Bảng tổng hợp có một dòng cho mỗi chi nhánh mỗi ngày. Các quầy cùng chi nhánh đều sửa dòng đó nên phải chờ nhau tới lúc `COMMIT`. Vẫn giữ giải pháp vì cả hệ thống chỉ có ~1.400 hóa đơn/ngày, còn một chi nhánh chịu được hơn 120 hóa đơn/giây. Nếu lượng hóa đơn tăng rất lớn thì chuyển sang bảng tổng hợp cập nhật bằng job.

## 4. Lấp đầy theo giờ

24 mốc giờ của một chi nhánh, ngày cách đây 45 ngày. Kết quả ba cách giống nhau.

| Cách | Logical reads | Thời gian |
|---|---|---|
| Không chỉ mục | 278.427 | 518,53 ms |
| Chỉ mục `(MaCN, ThoiGianRa)` | 8.534 | 117,61 ms |
| **Chỉ mục `(MaCN, ThoiGianVao)`, chỉ xét phiên vào trong 24 giờ trước mốc** | **285** | **19,52 ms** |

Chỉ mục theo giờ ra phải đọc mọi phiên từ ngày đang xem tới hiện tại, nên ngày càng cũ càng chậm. Cách thứ ba không bị vậy, và đúng vì job cuối ngày đóng mọi phiên (quyết định 22). `d_LapDay` đã dùng cách này; đối chiếu 288 mốc của 12 chi nhánh với định nghĩa gốc: 0 lệch.

## 5. Lần đo trước

Các file `D2-base`, `D2-index`, `D2-view`, `D3-base`, `D3-index` trong [img/](img/) là lần đo ngày 18/12/2026 của Phạm Anh Kiệt trên database demo 2 chi nhánh, SQL Server 2025. Cùng xu hướng: doanh thu 7.576 → 127 → 2 trang; lấp đầy 549 → 7 ms.

## 6. Chạy lại

Database tên `FitLife_A59_D_Bench` (theo yêu cầu của `06_seed_a.sql`). Cách chạy SQL Server bằng Docker xem [module B](../b/do-hieu-nang.md).

1. `01_tables_a.sql`, dữ liệu A theo [sinh-du-lieu.md](../a/sinh-du-lieu.md) với ngày tham chiếu hôm nay.
2. `01_tables_b.sql`, `01_tables_d.sql`, `02_procs_b.sql`, `02_procs_d.sql`, `03_indexes_b.sql`.
3. `06_seed_b.sql`, `06_seed_d.sql`, `07_seed_hoa_don_b.sql`, `tests/05_seed_b.test.sql`.
4. `benchmark/d_mock_check_in.sql`, `03_reports_d.sql`. **Không** chạy `04_optimize_d.sql`, script đo tự chạy từng phần.
5. `benchmark/d_benchmark.ps1`, rồi `benchmark/d_dong_thoi.ps1`.
