# Web FitLife Hub

React gọi API Express, mỗi đường dẫn API gọi đúng một stored procedure với tham số có kiểu. Không có câu SQL nào viết trong web.

## Chạy

Cần Node 22 trở lên và SQL Server 2022 cho phép đăng nhập bằng tài khoản SQL. Chưa có SQL Server thì dùng Docker theo [hướng dẫn](../docs/gd2/b/do-hieu-nang.md#6-chạy-lại).

1. Dựng dữ liệu, chạy từ thư mục gốc của repo, mất khoảng 2 phút. Với Docker, thay `-E` bằng `-C -U sa -P <mat_khau>`:

```powershell
sqlcmd -S 127.0.0.1,14330 -E -Q "CREATE DATABASE FitLife_Demo"
```

```powershell
sqlcmd -S 127.0.0.1,14330 -E -d FitLife_Demo -f 65001 -I -b -i sql/setup_demo.sql
```

2. Tạo tài khoản cho web, tự đặt mật khẩu mạnh:

```powershell
sqlcmd -S 127.0.0.1,14330 -E -d FitLife_Demo -b -v APP_PASSWORD="<mat_khau_web>" -i sql/setup_app_user.sql
```

3. Trong thư mục `app`: chép `.env.example` thành `.env`, điền mật khẩu vừa đặt, rồi:

```powershell
npm install
```

```powershell
npm run build
```

```powershell
npm start
```

Mở http://127.0.0.1:3000. Khi sửa giao diện thì dùng `npm run dev`. `npm test` chạy trọn 10 kịch bản trên database trong `.env`; lệnh này tạo thêm hội viên, PT và sản phẩm thử nên chỉ dùng với database demo.

## Màn hình

| Vai trò | Màn hình | Module |
|---|---|---|
| Lễ tân | Hội viên, bán hàng, cổng ra vào, lịch PT, hóa đơn | B, D, C |
| Quản lý chi nhánh | Báo cáo, kho, chăm sóc hội viên, nhân sự, lịch PT, cổng, hóa đơn | D, B, A, C |
| Ban giám đốc | Báo cáo toàn hệ thống, gói và sản phẩm, chi nhánh, nhân sự, tác vụ định kỳ, hiệu năng | A, B, D |
| Hội viên | Gói của tôi, tự đặt lịch PT | B, C |

## Demo 10 kịch bản

| Bước | Vai trò, màn hình | Làm gì |
|---|---|---|
| B2 | Lễ tân, Hội viên | Tìm mã 60030: xem hạng, điểm, gói, mã QR |
| D1, B1 | Lễ tân, Bán hàng | Bán gói Gym, gói PT và một sản phẩm: xem gói mới, điểm, thanh tạ hạng |
| C1 | Lễ tân, Cổng ra vào | Quét mã gói Gym: vào được. Quét mã gói PT: bị từ chối |
| C2 | Lễ tân, Lịch PT | Chọn một ô, mở "Thử hai người đặt cùng lúc". Hoặc mở hai tab, vào vai hai hội viên |
| C3 | Ban giám đốc, Tác vụ định kỳ | Chạy "Hoàn thành lịch PT tới giờ" |
| A2 | Ban giám đốc, Nhân sự | Điều chuyển một PT còn lịch: bị chặn. PT không còn lịch: được, hiệu lực từ ngày mai |
| A1 | Ban giám đốc, Báo cáo, Hoa hồng PT | Tháng trước: PT dạy ở hai chi nhánh |
| D2, D3 | Ban giám đốc, Báo cáo | Doanh thu theo tháng, lấp đầy theo giờ |
| Tối ưu | Ban giám đốc, Hiệu năng | Chạy so sánh cách cũ và cách mới |

Cổng chỉ nhận quét trong giờ mở cửa. Demo ngoài 6 đến 22 giờ thì đổi giờ ở màn Chi nhánh trước. Nên dựng lại database trong vài ngày trước buổi demo vì dữ liệu tính theo ngày chạy.

## Giới hạn

Bản demo cho chọn vai trò, không có mật khẩu người dùng, và menu theo vai trò không phải là phân quyền. Vì vậy máy chủ chỉ nhận kết nối từ chính máy đang chạy. Triển khai thật cần thêm đăng nhập và kiểm tra quyền theo chi nhánh.

## Backend và kiểm thử

- [Bảng tra 49 thao tác HTTP và 44 thủ tục SQL](server/README.md) có liên kết đến từng route, DTO, controller, service và mã SQL.
- [Swagger UI](http://127.0.0.1:3000/api-docs) và [OpenAPI JSON](http://127.0.0.1:3000/api-docs/openapi.json) chạy cùng Express. Thao tác ghi trong Swagger sẽ thay đổi dữ liệu.
- `npm run test:unit` chạy các ca không cần database. `npm run test:integration` chạy trên SQL Server demo. `npm test` chạy cả hai.
- Khi chuyển từ bản dùng toàn POST, hãy chạy `npm ci`, `npm run build`, khởi động lại Express rồi tải lại tab React để dùng đúng method mới.
