# GĐ2 Module D — Dữ liệu và đo hiệu năng

Issue #62, #66.

## 1. Kết quả đã đo (database demo, 18/12/2026)

SQL Server 2025; 500.000 hóa đơn, 330.000 phiên check-in, **2 chi nhánh**. Số liệu gốc và plan trong [img/](img/).

| Doanh thu tháng 10/2025, chi nhánh 1 | Logical reads | CPU | Thời gian |
|---|---|---|---|
| Bảng gốc | 7.576 | 93 ms | 29 ms |
| Phân vùng + chỉ mục | 127 | 16 ms | 8 ms |
| **Bảng tổng hợp** | **2** | 0 ms | 1 ms |

| Lấp đầy 24 mốc giờ ngày 01/10/2025, chi nhánh 1 | Đọc `CHECK_IN` | Đọc bảng tạm (Worktable) | CPU | Thời gian |
|---|---|---|---|---|
| Không chỉ mục | 10.824 | 3.172.256 | 3.405 ms | 549 ms |
| **Chỉ mục theo giờ ra** | **285** | 0 | 15 ms | 7 ms |

Không có chỉ mục, SQL Server so 24 mốc giờ với toàn bộ phiên nên phải đọc bảng tạm hơn 3 triệu lần. Kết quả trước và sau tối ưu giống nhau.

Giới hạn: tác dụng của phân vùng và chỉ mục được đo chung; dữ liệu chỉ có 2 chi nhánh, 2 hội viên; ngày xem lấp đầy gần cuối dữ liệu hay không ảnh hưởng nhiều tới chỉ mục theo giờ ra.

## 2. Đo lại trên dữ liệu ghép 12 chi nhánh — CHƯA CHẠY

[d_benchmark.ps1](../../../sql/benchmark/d_benchmark.ps1) đo riêng từng bước (bảng gốc, phân vùng, chỉ mục, bảng tổng hợp), báo cáo gói bán chạy 6 tháng, thời gian thanh toán trước/sau, và ba cách tính lấp đầy. Script và `d_mock_check_in.sql` **chưa được chạy lần nào**, có thể còn lỗi nhỏ.

Chuẩn bị database tên `FitLife_A59_D_Bench` (tên theo yêu cầu của `06_seed_a.sql`), máy nên trống ít nhất 2 GB RAM:

1. `01_tables_a.sql`, dữ liệu A theo [sinh-du-lieu.md](../a/sinh-du-lieu.md) với ngày tham chiếu hôm nay.
2. `01_tables_b.sql`, `01_tables_d.sql`, `02_procs_b.sql`, `02_procs_d.sql`, `03_indexes_b.sql`.
3. `06_seed_b.sql`, [06_seed_d.sql](../../../sql/06_seed_d.sql), `07_seed_hoa_don_b.sql`, `tests/05_seed_b.test.sql`.
4. `benchmark/d_mock_check_in.sql`, `03_reports_d.sql`. **Không** chạy `04_optimize_d.sql`, script đo tự chạy từng phần.
5. Chạy `d_benchmark.ps1`, rồi điền số vào đây.

## 3. Dữ liệu

| Bảng | Số dòng | Script |
|---|---|---|
| Sản phẩm trong `HANG_MUC_CUNG_CAP` | 150 | `06_seed_d.sql` |
| `TON_KHO` | 1.800 (150 × 12) | `06_seed_d.sql` |
| `HOA_DON` | 511.000 | `07_seed_hoa_don_b.sql`, sinh từ gói của B |
| `CHI_TIET_HOA_DON` | 525.600 | như trên |
