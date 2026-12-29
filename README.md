# FitLife Hub — Đồ án CSC12002 Cơ sở dữ liệu nâng cao

Thiết kế và cài đặt CSDL cho chuỗi phòng tập FitLife Hub (12 chi nhánh) trên **SQL Server**.

| File | Nội dung |
|---|---|
| [de.md](de.md) | Đề bài (chuyển từ [PDF](2627-CSDLNC-DA.CLC.pdf)) |
| [required.md](required.md) | Yêu cầu chi tiết từng giai đoạn |
| [docs/phan-cong.md](docs/phan-cong.md) | Phân công module, khóa chung, sprint, quy ước repo |
| [docs/quyet-dinh.md](docs/quyet-dinh.md) | Các chỗ đề chưa rõ và quyết định của nhóm |
| [docs/gd2/README.md](docs/gd2/README.md) | **Hồ sơ GĐ2**: kịch bản, giải pháp, số đo, cách cài đặt, mã lỗi |
| [docs/gd1/README.md](docs/gd1/README.md) | Hồ sơ GĐ1 tổng: lược đồ logic 13 quan hệ, khóa/PTH/dạng chuẩn, ràng buộc |
| [docs/gd1/a/](docs/gd1/a/README.md) | GĐ1 Module A: chi nhánh, nhân viên và hoa hồng |
| [docs/gd1/b/](docs/gd1/b/README.md) | GĐ1 Module B: hội viên, gói và điểm/hạng |
| [docs/gd1/c/](docs/gd1/c/README.md) | GĐ1 Module C: check-in, lịch hẹn PT và đánh giá HLV |
| [docs/gd1/d/](docs/gd1/d/README.md) | GĐ1 Module D: sản phẩm, hóa đơn và báo cáo |

Nhiệm vụ và tiến độ: tab **Issues** (lọc theo milestone `Sprint N` hoặc label `module-X`).

## Trạng thái GĐ1 (13/11/2026)

Đã chốt lại toàn bộ theo [lược đồ logic 13 quan hệ](docs/gd1/luoc-do-logic.png): quy trình, bảng tần suất, thiết kế logic và [28 quyết định](docs/quyet-dinh.md). Đã có [ERD quan niệm](docs/gd1/erd-tong.md). Báo cáo GĐ1 ở [bao-cao/](bao-cao/).

## Trạng thái GĐ2 (29/12/2026)

| Phần | A | B | C | D |
|---|---|---|---|---|
| Bảng, thủ tục, dữ liệu (2.0–2.4) | Xong | Xong | Xong | Xong |
| Đo hiệu năng (2.5) | Xong | Xong | Xong | Xong |
| Web (2.6) | Xong | Xong | Xong | Xong |
| Báo cáo (2.7) | [Có](docs/bao-cao/a.md) | [Có](docs/bao-cao/b.md) | [Có](docs/bao-cao/c.md) | [Có](docs/bao-cao/d.md) |

Còn lại: mỗi người tự đánh giá, nhóm thống nhất mức đóng góp trong [báo cáo nhóm](docs/bao-cao/nhom.md).

Bốn module đã ghép và chạy chung trên SQL Server 2022. Chạy web và demo: [app/README.md](app/README.md).

## Thành viên

| Module | Họ tên | MSSV | GitHub |
|---|---|---|---|
| A — Chi nhánh & Nhân sự | Nguyễn Phúc Hậu | 23120252 | phuchau26 |
| B — Hội viên, Gói & Thân thiết | Trương Nhật Đạt | 23120231 | nhaajtdajt |
| C — Check-in & Lịch hẹn PT | Ngô Gia An | 23120205 | bingsu1103 |
| D — Sản phẩm, Hóa đơn & Báo cáo | Phạm Anh Kiệt | 24120197 | KietPrime |
