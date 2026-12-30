# Web FitLife Hub

React dùng Axios để gọi Express qua HTTP. Mỗi thao tác API gọi một stored procedure với tham số có kiểu. SQL nằm trong [sql/](../sql/), theo [yêu cầu giai đoạn 2](../required.md#L28) và [quyết định 17 của nhóm](../docs/quyet-dinh.md#L25).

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
npm ci
```

```powershell
npm run build
```

```powershell
npm start
```

Mở [ứng dụng](http://127.0.0.1:3000) sau khi chạy `npm start`. Khi sửa giao diện, dừng `npm start` và chạy `npm run dev` để khởi động cả Express lẫn [Vite](http://127.0.0.1:5173).

## Nâng cấp web trên database demo đã có

Nếu đã dựng dữ liệu trước khi có chức năng phân trang, chạy một lần từ gốc repo bằng tài khoản quản trị. Thay tham số kết nối như ở bước 1 khi dùng Docker.

```powershell
sqlcmd -S 127.0.0.1,14330 -E -d FitLife_Demo -f 65001 -I -b -i sql/11_web_paging.sql
```

Sau đó build lại và khởi động lại Express. Bộ cài mới đã bao gồm script này. Script chỉ tạo hoặc cập nhật sáu thủ tục và cấp quyền cho các role hiện có, giữ nguyên dữ liệu và chỉ mục.

Các màn hình nhân sự, hóa đơn, kho, sản phẩm, chăm sóc hội viên, cổng và lịch sử tập hỗ trợ 10, 20, 50 hoặc 100 dòng/trang. Đổi bộ lọc sẽ về trang đầu. Có thể gõ tên không dấu như `Nguyen`. Xem [quy ước API và ví dụ](server/README.md#phân-trang-và-tìm-kiếm).

## Cấu hình môi trường

Mẫu dùng chung nằm ở [.env.example](.env.example). Giữ thông tin đăng nhập trong `.env` trên máy và chỉ đưa biến công khai vào nhóm `VITE_*`.

| Biến | Mặc định trong mẫu | Nơi sử dụng |
|---|---|---|
| `DB_SERVER`, `DB_PORT` | `127.0.0.1`, `14330` | Express kết nối SQL Server |
| `DB_NAME`, `DB_USER`, `DB_PASSWORD` | `FitLife_Demo`, `fitlife_app`, để trống mật khẩu | Điền mật khẩu của tài khoản web trước khi chạy |
| `PORT` | `3000` | Express phục vụ API và bản build, Vite chuyển tiếp `/api` tới cổng này |
| `DEV_PORT` | `5173` | Cổng riêng của Vite trong chế độ phát triển |
| `VITE_API_BASE_URL` | `/api` | Tiền tố chung cho các hàm Axios |
| `VITE_API_TIMEOUT_MS` | `65000` | Thời gian chờ tính bằng ms, dài hơn giới hạn 60 giây của truy vấn SQL |

Giữ `/api` khi chạy tại máy. Nếu dùng URL khác nguồn, máy chủ đích cần cho phép CORS. Vite đưa giá trị `VITE_*` vào JavaScript khi build. Sau khi đổi, chạy lại `npm run dev` hoặc `npm run build` tương ứng. Sau khi đổi cấu hình Express, khởi động lại Node.

## Frontend React

[main.jsx](src/main.jsx) khởi tạo React và BrowserRouter. [App.jsx](src/App.jsx) ghi nhớ vai trò trong từng tab và chọn màn hình đầu tiên.

| Thư mục | Trách nhiệm |
|---|---|
| [pages/](src/pages/) | Màn chọn vai trò và 14 màn hình nghiệp vụ |
| [routes/](src/routes/) và [layouts/](src/layouts/) | Ánh xạ đường dẫn tới trang, hiển thị menu và khung ứng dụng |
| [config/](src/config/) và [context/](src/context/) | Cấu hình API, menu theo vai trò, phiên hiện tại và thông báo |
| [api/](src/api/) | Axios client dùng chung và 13 module tương ứng 13 nhóm route Express |
| [hooks/](src/hooks/) | `useQuery` tải dữ liệu khi bộ lọc đổi, hủy yêu cầu cũ. `useAction` xử lý thao tác từ nút bấm và báo lỗi |
| [components/](src/components/) | Bảng, biểu mẫu, hộp thoại, ô tra cứu hội viên, QR và các thành phần dùng lại |
| [lib/](src/lib/) và [styles/](src/styles/) | Định dạng số, tiền, ngày giờ, đọc biểu mẫu và CSS |

Ví dụ ở [trang lịch PT](src/pages/AppointmentsPage.jsx), `useQuery(appointmentApi.getAvailableSlots, { MaCN, Ngay })` tải khung trống. [appointment.api.js](src/api/appointment.api.js) khai báo GET để xem lịch, POST để đặt và PATCH để hủy. Tra tiếp ở [bảng nối React, Express và SQL](server/README.md#tìm-file-theo-chức-năng).

[client.js](src/api/client.js) dùng request interceptor để bỏ bộ lọc trống `null` và `undefined`, giữ `false` và `0`. SĐT và CCCD đi trong JSON qua POST khi tra cứu. Response interceptor trả về các tập kết quả theo đúng thứ tự, giữ `status` và mã nghiệp vụ `ma` khi có lỗi. Khi mất mạng hoặc hết thời gian chờ, ứng dụng báo lỗi và không tự gửi lại thao tác ghi.

Sau khi thanh toán thành công, [màn hình hóa đơn](src/components/CheckoutReceipt.jsx) giữ mã hóa đơn ngay cả khi không tải được hồ sơ. Nút **Tải lại** chỉ đọc hồ sơ bằng GET.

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

- [Bảng tra 49 thao tác HTTP và các thủ tục SQL](server/README.md) có liên kết đến từng route, DTO, controller, service và mã SQL.
- [Swagger UI](http://127.0.0.1:3000/api-docs) và [OpenAPI JSON](http://127.0.0.1:3000/api-docs/openapi.json) chạy cùng Express. Thao tác ghi trong Swagger sẽ thay đổi dữ liệu.
- `npm run test:unit` chạy không cần database. [Test frontend](test/unit/frontend.test.js) đối chiếu method và đường dẫn của 49 hàm Axios với Express, kiểm tra cấu hình, dữ liệu và xử lý lỗi.
- `npm run test:integration` chạy [kịch bản nghiệp vụ](test/kich-ban.test.js) qua Express và SQL Server, sau đó chạy [kiểm thử phân trang](test/paging.test.js). `npm test` chạy cả hai bộ. **Chỉ dùng database thử nghiệm** vì các kịch bản ghi thêm dữ liệu và tạm đổi giờ mở cửa.
- Khi chuyển từ bản dùng toàn POST, hãy chạy `npm ci`, `npm run build`, khởi động lại Express rồi tải lại tab React để dùng đúng method mới.
