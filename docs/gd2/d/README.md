# FitLife Hub · Module D

[Thiết kế và kết quả đo](../../bao-cao/d.md) · [Phân tích D1–D3](kich-ban.md) · [Phạm vi #83](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/83)

## Demo độc lập trên Windows

SQL Server 2022+ ở localhost, compatibility level từ 160 (GENERATE_SERIES), Windows Authentication, ODBC Driver 18, sqlcmd, Node.js 22 x64 và npm. Bản đã thử dùng SQL Server 2025 và Node 22.20. Mở PowerShell tại thư mục gốc repo. Chỉ cài một lần trên máy chưa có database FitLife_D_Kiet_Demo.

```powershell
sqlcmd -S localhost -E -C -I -b -f 65001 -i sql/demo/d_install.sql
```

Lệnh này tạo DB riêng có dữ liệu A/B/C tối thiểu, hai chi nhánh, hội viên 1 và 2, nhân viên 1 và 2 tương ứng chi nhánh, nhân viên 3 đã nghỉ, hai sản phẩm và hai gói. Dữ liệu lịch sử phục vụ đo, không mô phỏng toàn bộ vòng đời nhập kho hay công tác của ba module kia.

```powershell
Set-Location app
npm ci
npm run build
npm test
npm start
```

Test chỉ chạy trên tên DB demo, có ghi đơn thử, tạo sản phẩm thử rồi ngừng bán. Khi ép tràn điểm để thử rollback, console ghi lỗi số học mong đợi. Mở http://127.0.0.1:3083. Dừng server bằng Ctrl+C. Các lần sau chỉ cần npm start trong app. Biến PORT đổi cổng và FITLIFE_SQL nhận chuỗi kết nối ODBC. Mặc định dùng tài khoản Windows hiện tại, máy cục bộ, không cần lưu mật khẩu.

1. Chọn hội viên 1, nhân viên 1, bình nước và gói Gym. Giảm 50.000 đồng, thanh toán 585.000 đồng và mở lại biên nhận bằng mã đơn.
2. Mở Sản phẩm & kho, kiểm tra tồn, nhập thêm bằng số dương, điều chỉnh giảm bằng số âm. Chỉ ngừng bán tại chi nhánh khi tồn bằng 0.
3. Mở Báo cáo, chọn chi nhánh 1, từ 01/10 đến 31/10/2025, ngày đo 01/10/2025. Đối chiếu thực thu 1.785.600.000 đồng và lấp đầy lúc 0 giờ là 225%.

## Đo lại từ đầu

Trên instance localhost mới, thay bước d_install bằng các lệnh dưới đây để đo trước khi tạo chỉ mục. Script benchmark tự cài phần tối ưu, tạo index trên CHECK_IN mẫu và ghi lại XML cùng IO/TIME trong img. Ảnh PNG đi kèm trình bày các toán tử từ XML của lần đo trong báo cáo. Mở .sqlplan bằng SSMS để xem đầy đủ.

```powershell
sqlcmd -S localhost -E -C -I -b -f 65001 -i sql/demo/d_setup.sql
sqlcmd -S localhost -E -C -I -b -f 65001 -d FitLife_D_Kiet_Demo -i sql/demo/d_seed.sql
./sql/demo/d_benchmark.ps1
```

Nếu máy chặn tệp ps1, chạy nội dung d_benchmark.ps1 trực tiếp trong PowerShell từ thư mục gốc. Mỗi lệnh sqlcmd cần hoàn tất thành công trước khi chạy bước tiếp.

## Ghép vào bản nhóm

Chỉ dùng sql/01_tables_d.sql sau các bảng của A và B. Sau khi C có CHECK_IN và B có thủ tục thanh toán, chạy sql/04_optimize_d.sql, sql/02_procs_d.sql rồi sql/03_reports_d.sql. Không dùng sql/demo trong DB nhóm. Đặt ARITHABORT, ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON và NUMERIC_ROUNDABORT OFF khi ghi bảng có indexed view.

- Hợp đồng tạm thời dùng khóa A/B kiểu int, MaHM identity, Gia theo đồng, tên cột theo GĐ1. B cần cung cấp dbo.sp_CapNhatDiemHang @MaHD bigint tạo đủ số gói và cập nhật điểm/hạng, không trả result set, không commit giao dịch ngoài, THROW khi lỗi. Nếu B công bố chữ ký khác, cập nhật lời gọi trong d_ThanhToan.
- A cần cung cấp lịch sử công tác và khung web. API Express ở app/api.js dùng POST JSON dưới /api/d, gọi thủ tục qua tham số ODBC. React nằm ở app/src/main.jsx. Mã nhân viên nhập tay phục vụ demo, cần nối danh tính và quyền chi nhánh từ khung nhóm khi tích hợp.
- D đọc CHECK_IN theo MaCN, ThoiGianVao, ThoiGianRa. Index trên dữ liệu mô phỏng cần C đánh giá cùng phương án phân vùng của C.
