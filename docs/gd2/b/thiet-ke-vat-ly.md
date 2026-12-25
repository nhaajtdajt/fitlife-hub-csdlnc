# GĐ2 Module B — Thiết kế vật lý

Issue #44, #81. Script: [01_tables_b.sql](../../../sql/01_tables_b.sql). Kiểu dữ liệu dùng chung với cả nhóm: mã `INT` (riêng `MaHD` là `BIGINT`), tiền `BIGINT` đồng, ngày `DATE`, `HoTen` `NVARCHAR(100)`, `SDT` `CHAR(10)`.

## HOI_VIEN

| Cột | Kiểu | Rỗng | Ràng buộc | Lý do |
|---|---|---|---|---|
| MaHV | INT IDENTITY | Không | PK (clustered) | Mã tự sinh, tăng dần nên thêm vào cuối bảng |
| HoTen | NVARCHAR(100) | Không | | Tiếng Việt, dài ngắn khác nhau; khớp `NHAN_VIEN` |
| SDT | CHAR(10) | Không | UNIQUE | Số Việt Nam luôn 10 chữ số; định dạng do thủ tục kiểm tra |
| Email | VARCHAR(100) | Có | | |
| CCCD | CHAR(12) | Không | UNIQUE, CHECK toàn chữ số | Luôn 12 chữ số |
| GioiTinh | NCHAR(4) | Không | CHECK Nam, Nữ, Khác | "Khác" có 4 ký tự |
| NgaySinh, NgayDangKy | DATE | Không | CHECK `NgaySinh < NgayDangKy` | |
| MaCN | INT | Không | FK CHI_NHANH | Chi nhánh đăng ký |
| TongChiTieu | BIGINT | Không | mặc định 0, CHECK ≥ 0 | Lưu sẵn để giải vấn đề 4 |
| DiemTichLuy | INT | Không | mặc định 0, CHECK ≥ 0 | |
| Hang | CHAR(10) | Không | mặc định Silver, CHECK khớp `TongChiTieu` (R10) | Độ dài cố định nên đổi hạng không làm dòng dài ra, không gây tách trang |

## HANG_MUC_CUNG_CAP

| Cột | Kiểu | Rỗng | Ràng buộc |
|---|---|---|---|
| MaHM | INT IDENTITY | Không | PK |
| TenSanPham | NVARCHAR(150) | Không | |
| LoaiHangMuc | NVARCHAR(30) | Không | CHECK theo loại (R05) |
| Gia | BIGINT | Không | CHECK > 0 |
| ThoiHanThang, SoBuoiBanDau | INT | Có | CHECK theo loại (R05) |
| DangKinhDoanh | BIT | Không | mặc định 1 |

## GOI_HOI_VIEN

| Cột | Kiểu | Rỗng | Ràng buộc |
|---|---|---|---|
| MaGHV | INT IDENTITY | Không | PK, cũng là mã QR |
| MaHV | INT | Không | FK HOI_VIEN |
| MaHM | INT | Không | FK HANG_MUC_CUNG_CAP |
| NgayKichHoat, NgayHetHan | DATE | Không | CHECK `NgayHetHan > NgayKichHoat` |
| SoBuoiConLai | INT | Có | CHECK ≥ 0; Gym/Yoga để trống |

## Ai đảm bảo ràng buộc nào

| Ràng buộc | Nơi đảm bảo |
|---|---|
| R04, R05, R10 | `CHECK`, `UNIQUE` của bảng |
| R11 (chi tiêu, điểm khớp hóa đơn) | `sp_CapNhatDiemHang` khi thanh toán; `b_ResetHangDauNam` đầu năm |
| R12, R13 (đúng loại, hạn, số lượng gói) | `sp_CapNhatDiemHang` là nơi duy nhất tạo gói; vai trò `fitlife_b` bị `DENY` ghi thẳng vào bảng |
