# Hồ sơ giai đoạn 2 — Mức vật lý và cài đặt

## Đọc theo yêu cầu của đề

| Yêu cầu | A — Chi nhánh, nhân sự | B — Hội viên, gói, hạng | C — Check-in, lịch PT | D — Bán hàng, báo cáo |
|---|---|---|---|---|
| Thiết kế vật lý | [a](a/thiet-ke-vat-ly.md) | [b](b/thiet-ke-vat-ly.md) | [c](c/giai-phap.md) | [script](../../sql/01_tables_d.sql) |
| Kịch bản | [a](a/kich-ban.md) | [b](b/kich-ban.md) | [c](c/kich-ban.md) | [d](d/kich-ban.md) |
| Ma trận tham chiếu | [a](a/ma-tran-tham-chieu.md) | [b](b/ma-tran-tham-chieu.md) | [c](c/kich-ban.md) | [d](d/kich-ban.md) |
| Phân tích truy vấn | [a](a/phan-tich-truy-van.md) | [b](b/phan-tich-truy-van.md) | [c](c/kich-ban.md) | [d](d/phan-tich-truy-van.md) |
| Giải pháp | [a](a/giai-phap.md) | [b](b/giai-phap.md) | [c](c/giai-phap.md) | [d](d/giai-phap.md) |
| Kết quả đo | [a](a/do-hieu-nang.md) | [b](b/do-hieu-nang.md) | [c](c/benchmark.md), [cổng](c/nfr.md) | [d](d/do-hieu-nang.md) |

[Chuỗi 10 kịch bản liên quan nhau](kich-ban-tong.md) nối cả bốn module.

## Năm vấn đề bắt buộc

| # | Vấn đề | Giải pháp | Bằng chứng |
|---|---|---|---|
| 1 | Nghẽn check-in | Tra gói theo khóa chính, indexed view quyền vào cổng, phân vùng `CHECK_IN` theo tháng | [Tra quyền dưới 50 ms và giới hạn phép đo](c/nfr.md) |
| 2 | Trùng lịch PT | Chỉ mục duy nhất có điều kiện `(MaNV, NgayTap, ThoiGianBatDau)` khi chưa hủy | [Hai người đặt cùng lúc, một người được](c/giai-phap.md) |
| 3 | Báo cáo chậm | Phân vùng `HOA_DON`, bảng tổng hợp theo ngày và chi nhánh | [7.356 → 2 trang](d/do-hieu-nang.md) |
| 4 | Tính lại hạng khi thanh toán | Lưu sẵn chi tiêu, điểm, hạng và cộng dồn | [7.421 → 3 trang](b/do-hieu-nang.md) |
| 5 | Hoa hồng sai khi PT điều chuyển | Lịch sử công tác theo khoảng ngày, tra đúng chi nhánh tại ngày dạy | [Sai 1.998/3.780 buổi khi không có lịch sử](a/do-hieu-nang.md) |

## Cài đặt

Chạy từ thư mục gốc, cần SQL Server 2022 và `sqlcmd`. Với Docker xem [cách chạy](b/do-hieu-nang.md).

| Mục đích | Script | Database |
|---|---|---|
| Demo, web: đủ bảng, thủ tục và dữ liệu | [setup_demo.sql](../../sql/setup_demo.sql) | trống, tên `FitLife_Demo*` |
| Chỉ bảng, thủ tục, chỉ mục, quyền | [install_gd2.sql](../../sql/install_gd2.sql) | trống |
| Chỉ 13 bảng | [create_tables.sql](../../sql/create_tables.sql) | trống |

```powershell
sqlcmd -S .\SQLEXPRESS -E -Q "CREATE DATABASE FitLife_Demo"
```

```powershell
sqlcmd -S .\SQLEXPRESS -E -d FitLife_Demo -f 65001 -I -b -i sql/setup_demo.sql
```

Số ở đầu tên file là thứ tự trong từng module. Thứ tự chạy giữa các module nằm trong `install_gd2.sql`.

Web: [app/README.md](../../app/README.md). Tài khoản riêng cho web: [setup_app_user.sql](../../sql/setup_app_user.sql).

## Mã lỗi

Mỗi module một dải riêng để web hiện đúng thông báo. Thủ tục mới lấy số tiếp theo trong dải của module mình.

| Dải | Module |
|---|---|
| 51000–51022 | C: 51000–51005 và 51022 ở cổng, 51010–51021 ở lịch PT |
| 51100–51302 | A: 51100–51102 hoa hồng, 51200–51209 điều chuyển, 51210–51215 quản lý, 51300–51302 đồng bộ |
| 51400–51410 | B ([ý nghĩa từng mã](b/giai-phap.md)) |
| 51501–51514 | D |
| 547, 2601, 2627 | SQL Server: vi phạm `CHECK`/khóa ngoại, trùng dữ liệu duy nhất |

Các số khác từ 51480 trở đi chỉ dùng trong script dữ liệu mẫu, đo và kiểm thử.

## Tác vụ định kỳ

SQL Server Express không có SQL Server Agent, nên dùng Windows Task Scheduler.

| Tác vụ | Khi nào | Lệnh |
|---|---|---|
| Đồng bộ chi nhánh nhân viên (A) | 00:00 hằng ngày | [van-hanh-dong-bo.md](a/van-hanh-dong-bo.md) |
| Đóng phiên quá hạn, hoàn thành lịch PT (C) | mỗi phút | [jobs_c.sql](../../sql/jobs_c.sql) |
| Tính lại chi tiêu và hạng (B) | 00:00 ngày 1/1 | [giai-phap.md](b/giai-phap.md) |

## Kiểm thử

| Phạm vi | File |
|---|---|
| A | [01_tables_a](../../sql/tests/01_tables_a.test.sql), [02_solutions_a](../../sql/tests/02_solutions_a.test.ps1), [03_seed_a](../../sql/tests/03_seed_a.test.sql), [09_admin_a](../../sql/tests/09_admin_a.test.sql) |
| B, ghép thanh toán của D | [04_module_b](../../sql/tests/04_module_b.test.sql) (biến `D` đặt là `sql`), [05_seed_b](../../sql/tests/05_seed_b.test.sql) |
| D | [06_module_d](../../sql/tests/06_module_d.test.sql), [07_dong_thoi_d](../../sql/tests/07_dong_thoi_d.test.ps1) |
| C | [08_module_c](../../sql/tests/08_module_c.test.sql), [bộ thử đầy đủ](../../sql/tests/c/run.py) |
| Cả bốn module | [team_check.sql](../../sql/tests/c/team_check.sql) |
| Mười kịch bản qua API | [kich-ban.test.js](../../app/test/kich-ban.test.js) |
