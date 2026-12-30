# Backend FitLife Hub

Chạy theo [hướng dẫn ứng dụng](../README.md). Xem [Swagger UI](http://127.0.0.1:3000/api-docs) hoặc [OpenAPI JSON](http://127.0.0.1:3000/api-docs/openapi.json). Swagger gửi request tới database đang kết nối. Dùng database demo khi thử thao tác ghi.

## Từ giao diện đến câu SQL

Ví dụ, khi mở màn hình lịch PT, React gọi `GET /api/lich-pt/trong?MaCN=1&Ngay=2026-12-31`. Thay ngày mẫu bằng ngày tương lai để xem các khung còn trống.

1. [AppointmentsPage.jsx](../src/pages/AppointmentsPage.jsx) truyền hàm [appointmentApi.getAvailableSlots](../src/api/appointment.api.js) cho [useQuery](../src/hooks/useQuery.js). [Axios client](../src/api/client.js) mã hóa bộ lọc thành query string.
2. [app.js](app.js) gắn router tại `/api`. [appointment.routes.js](routes/appointment.routes.js) chọn DTO và controller theo method và đường dẫn.
3. [validate.middleware.js](middlewares/validate.middleware.js) áp dụng [getAvailableSlotsDto](dtos/appointment.dto.js). Chuỗi mã trên URL chuyển thành số. Kết quả hợp lệ nằm trong `req.validated`.
4. [Controller](controllers/appointment.controller.js) nhận request và trả JSON. [Service](services/appointment.service.js) chọn `C_LichTrong` và khai báo kiểu SQL của từng tham số.
5. [execute.js](db/execute.js) dùng [connection pool](db/connection.js) để gọi `dbo.C_LichTrong`. [Câu SELECT](../../sql/04_pt_c.sql#L24) lấy khung từ `C_Khung`, bỏ giờ đã qua và giờ đã có lịch chưa hủy.
6. [mapper.js](db/mapper.js) giữ cấu trúc mảng các tập kết quả. Ví dụ `[[{"MaNV":6,"Gio":"10:00"}]]` là một tập có một dòng. Tra hội viên trả hai tập, lần lượt là hồ sơ và các gói còn hiệu lực.

Một API có thể chạy nhiều câu SQL. Khi thanh toán, [d_ThanhToan](../../sql/02_procs_d.sql#L3) kiểm tra giỏ, ghi hóa đơn và chi tiết, trừ kho, gọi [sp_CapNhatDiemHang](../../sql/02_procs_b.sql#L9) rồi commit. Các thao tác này dùng chung một giao dịch. Khóa và ràng buộc chống trùng lịch cũng do SQL Server quản lý.

## Vai trò của thư mục SQL

- [docs/gd2](../../docs/gd2/README.md) giải thích thiết kế vật lý, ma trận, lựa chọn chỉ mục và kết quả đo.
- [sql/install_gd2.sql](../../sql/install_gd2.sql) cài bảng, ràng buộc, chỉ mục, phân vùng, view, hàm, thủ tục và quyền. [setup_demo.sql](../../sql/setup_demo.sql) gọi bộ cài, thêm thủ tục so sánh và dữ liệu mẫu. [setup_app_user.sql](../../sql/setup_app_user.sql) cấp quyền cho tài khoản web.
- Ứng dụng gọi thủ tục đã cài trong database. Khi sửa file SQL, cần triển khai lại đối tượng tương ứng vào đúng database. Khởi động lại Node.js chỉ nạp mã JavaScript.
- [sql/benchmark](../../sql/benchmark/) và [sql/tests](../../sql/tests/) phục vụ đo lường và kiểm thử. Các request thường ngày không chạy lại bộ cài hay các script này.

## Thay đổi HTTP so với bản f4e0018

Bản cũ đăng ký tất cả thủ tục qua một vòng lặp `api.post`, còn frontend gửi mọi tham số trong JSON. Bản mới thay các lời gọi đó bằng method theo nghiệp vụ. React và test đã chuyển cùng backend. Client cũ cần cập nhật theo bảng bên dưới.

| Nhu cầu | Cách gọi |
|---|---|
| Đọc dữ liệu | GET với query string, bỏ bộ lọc không có giá trị. Boolean dùng `true` hoặc `false`. |
| Tìm hội viên | GET theo MaHV. Dùng POST `/api/hoi-vien/tra-cuu` với JSON khi tìm theo SDT hoặc CCCD để tránh thông tin cá nhân trên URL. |
| Tạo dữ liệu, gửi lệnh, chạy tác vụ | POST. Ví dụ quét cổng, tạo lịch, thanh toán, điều chuyển PT. |
| Thêm, sửa chi nhánh và sản phẩm | Thay `chi-nhanh/luu` và `san-pham/luu` bằng POST khi tạo, PUT khi thay toàn bộ trường có thể chỉnh sửa. ID của PUT nằm trên URL. |
| Cập nhật một phần | PATCH. Hủy lịch PT chỉ đổi trạng thái, lịch sử vẫn còn. |
| Mở bán, điều chỉnh và ngừng bán | POST `/api/kho` nhận MaCN, MaHM, Luong. PATCH `/api/kho/:MaCN/:MaHM` nhận Luong chênh lệch. DELETE cùng URL chỉ xóa dòng tồn kho bằng 0, giữ lại sản phẩm. |

Thành công trả HTTP 200 và các tập kết quả gốc. Lỗi trả `{"loi":"...","ma":51016}` với mã SQL nếu có. [Bộ ánh xạ lỗi SQL](db/sqlErrorMapper.js) phân loại lỗi nghiệp vụ. [Middleware xử lý lỗi](middlewares/error.middleware.js) trả 400 khi sai đầu vào, 409 khi xung đột, 413 khi vượt 100 KB và 500 khi có lỗi hệ thống. Router trả 404 khi không có URL, 405 khi sai method và header Allow liệt kê method hợp lệ.

## Tìm file theo chức năng

| Route | React | DTO | Controller | Service |
|---|---|---|---|---|
| [Chi nhánh](routes/branch.routes.js) | [branch.api.js](../src/api/branch.api.js) | [branch.dto.js](dtos/branch.dto.js) | [branch.controller.js](controllers/branch.controller.js) | [branch.service.js](services/branch.service.js) |
| [Nhân sự](routes/employee.routes.js) | [employee.api.js](../src/api/employee.api.js) | [employee.dto.js](dtos/employee.dto.js) | [employee.controller.js](controllers/employee.controller.js) | [employee.service.js](services/employee.service.js) |
| [Hoa hồng](routes/commission.routes.js) | [commission.api.js](../src/api/commission.api.js) | [commission.dto.js](dtos/commission.dto.js) | [commission.controller.js](controllers/commission.controller.js) | [commission.service.js](services/commission.service.js) |
| [Hội viên](routes/member.routes.js) | [member.api.js](../src/api/member.api.js) | [member.dto.js](dtos/member.dto.js) | [member.controller.js](controllers/member.controller.js) | [member.service.js](services/member.service.js) |
| [Gói tập](routes/package.routes.js) | [package.api.js](../src/api/package.api.js) | [package.dto.js](dtos/package.dto.js) | [package.controller.js](controllers/package.controller.js) | [package.service.js](services/package.service.js) |
| [Cổng ra vào](routes/checkin.routes.js) | [checkin.api.js](../src/api/checkin.api.js) | [checkin.dto.js](dtos/checkin.dto.js) | [checkin.controller.js](controllers/checkin.controller.js) | [checkin.service.js](services/checkin.service.js) |
| [Lịch PT](routes/appointment.routes.js) | [appointment.api.js](../src/api/appointment.api.js) | [appointment.dto.js](dtos/appointment.dto.js) | [appointment.controller.js](controllers/appointment.controller.js) | [appointment.service.js](services/appointment.service.js) |
| [Sản phẩm](routes/product.routes.js) | [product.api.js](../src/api/product.api.js) | [product.dto.js](dtos/product.dto.js) | [product.controller.js](controllers/product.controller.js) | [product.service.js](services/product.service.js) |
| [Kho hàng](routes/inventory.routes.js) | [inventory.api.js](../src/api/inventory.api.js) | [inventory.dto.js](dtos/inventory.dto.js) | [inventory.controller.js](controllers/inventory.controller.js) | [inventory.service.js](services/inventory.service.js) |
| [Hóa đơn](routes/invoice.routes.js) | [invoice.api.js](../src/api/invoice.api.js) | [invoice.dto.js](dtos/invoice.dto.js) | [invoice.controller.js](controllers/invoice.controller.js) | [invoice.service.js](services/invoice.service.js) |
| [Báo cáo](routes/report.routes.js) | [report.api.js](../src/api/report.api.js) | [report.dto.js](dtos/report.dto.js) | [report.controller.js](controllers/report.controller.js) | [report.service.js](services/report.service.js) |
| [Tác vụ định kỳ](routes/job.routes.js) | [job.api.js](../src/api/job.api.js) | [emptyBody](dtos/common.dto.js) | [job.controller.js](controllers/job.controller.js) | [job.service.js](services/job.service.js) |
| [Hiệu năng](routes/performance.routes.js) | [performance.api.js](../src/api/performance.api.js) | [performance.dto.js](dtos/performance.dto.js) | [performance.controller.js](controllers/performance.controller.js) | [performance.service.js](services/performance.service.js) |

## Phân trang và tìm kiếm

[executeList](db/list.js) gọi thủ tục gốc trong bảng tra bên dưới khi chỉ có tham số cũ. Các màn hình chọn vai trò, bán hàng, tra chi tiết hóa đơn và chuỗi demo vẫn dùng cách gọi cũ. Khi có `page`, `pageSize`, `q` hoặc bộ lọc mới, API gọi [thủ tục phân trang](../../sql/11_web_paging.sql). SQL lọc trước, sắp xếp có khóa duy nhất và dùng `OFFSET/FETCH`.

| GET dưới `/api` | Từ khóa `q` | Bộ lọc mới | Thủ tục phân trang |
|---|---|---|---|
| `/nhan-vien` | Tên hoặc mã nhân viên | Dùng lại chi nhánh, chức vụ và trạng thái nghỉ | `a_NhanVienTrang` |
| `/hoa-don` | Mã hóa đơn, hội viên hoặc nhân viên | `HinhThuc` | `d_HoaDonTrang` |
| `/danh-muc` | Tên hoặc mã hàng mục | `Loai`, `DangKinhDoanh`, `MaCN` để xem kho, `HetHang` khi chọn kho | `d_DanhMucTrang` |
| `/hoi-vien/sap-het-han` | Tên hoặc mã hội viên | Dùng lại `MaCN`, `SoNgay` (mặc định 7) | `b_ChamSocTrang` |
| `/hoi-vien/lau-chua-quay-lai` | Tên hoặc mã hội viên | Dùng lại `MaCN`, `SoNgay` (mặc định 30) | `b_ChamSocTrang` |
| `/cong/hien-dien` | Tên, mã hội viên hoặc mã gói | `ThietBi` khớp tên cổng vào | `C_HienDienTrang` |
| `/lich-su-tap` | Tên PT, mã PT, mã lịch hoặc theo lượt vào tìm cổng, mã lượt, mã gói | `MaCN`, `Loai=PT` (mặc định khi phân trang) hoặc `Loai=Vao`, `TrangThai=0/1/2` cho lịch PT | `C_LichSuTrang` |

Ví dụ `GET /api/nhan-vien?MaCN=1&q=Nguyen&page=2&pageSize=10`. Tìm theo một phần tên, không phân biệt hoa thường và dấu. Mã số khớp chính xác. Giới hạn từ khóa 100 ký tự. Trang bắt đầu từ 1, mặc định 20 dòng, tối đa 100.

Kết quả có dạng `[rows, [{page, pageSize, total, totalPages}]]`. Tập đầu rỗng nếu vượt trang cuối. `total` đếm các dòng khớp trên tất cả các trang. Cổng trả thêm `present` trong metadata để hiển thị số người có mặt trước khi lọc. Kho theo `MaCN` trả thêm tập thứ ba gồm sản phẩm có thể mở bán, độc lập với trang đang xem.

- Xem chi tiết bằng `GET /api/hoa-don?MaHD=...` và bỏ các tham số mới để lấy cả dòng hàng.
- Lịch sử của hội viên dùng hai truy vấn độc lập cho lịch PT và lượt vào. `Loai=Vao` cần `MaHV`, không nhận `MaNV` hay `TrangThai`.
- Hai danh sách chăm sóc và danh sách hiện diện tái sử dụng thủ tục gốc trên SQL Server rồi lọc bảng tạm. Phân trang giới hạn dữ liệu trả về web. Số đo trong báo cáo vẫn áp dụng cho truy vấn gốc.

## Bảng tra 49 thao tác HTTP và 44 thủ tục gốc

Các tham số có dấu hai chấm trên URL cần thay bằng mã thực. Ví dụ `/api/kho/1/42` chỉ sản phẩm 42 ở chi nhánh 1.

| Method và URL | Chức năng | Hàm service | Thủ tục và file SQL |
|---|---|---|---|
| `GET /api/chi-nhanh` | Danh sách chi nhánh | [listBranches](services/branch.service.js) | [a_DanhSachChiNhanh](../../sql/06_admin_procs_a.sql#L16) |
| `POST /api/chi-nhanh` | Thêm chi nhánh | [saveBranch](services/branch.service.js) | [a_LuuChiNhanh](../../sql/06_admin_procs_a.sql#L28) |
| `PUT /api/chi-nhanh/:MaCN` | Thay toàn bộ thông tin chi nhánh | [saveBranch](services/branch.service.js) | [a_LuuChiNhanh](../../sql/06_admin_procs_a.sql#L28) |
| `GET /api/nhan-vien` | Danh sách nhân viên | [listEmployees](services/employee.service.js) | [a_DanhSachNhanVien](../../sql/06_admin_procs_a.sql#L58) |
| `GET /api/nhan-vien/ho-so` | Hồ sơ và lịch sử công tác | [getEmployeeProfile](services/employee.service.js) | [a_HoSoNhanVien](../../sql/06_admin_procs_a.sql#L71) |
| `POST /api/nhan-vien/tiep-nhan` | Tiếp nhận nhân viên | [hireEmployee](services/employee.service.js) | [a_TiepNhanNhanVien](../../sql/06_admin_procs_a.sql#L84) |
| `PATCH /api/nhan-vien/cap-nhat` | Sửa thông tin và lương | [updateEmployee](services/employee.service.js) | [a_CapNhatNhanVien](../../sql/06_admin_procs_a.sql#L104) |
| `POST /api/nhan-vien/dieu-chuyen` | Điều chuyển PT | [transferTrainer](services/employee.service.js) | [a_DieuChuyenPT](../../sql/03_write_procs_a.sql#L4) |
| `PATCH /api/nhan-vien/nghi-viec` | Ghi nhận nghỉ việc | [terminateEmployment](services/employee.service.js) | [a_NghiViec](../../sql/06_admin_procs_a.sql#L116) |
| `GET /api/hoa-hong` | Tính hoa hồng theo tháng | [getCommissions](services/commission.service.js) | [a_TinhHoaHong](../../sql/02_procs_a.sql#L4) |
| `GET /api/hoa-hong/muc` | Lịch sử mức hoa hồng | [getCommissionRates](services/commission.service.js) | [a_MucHoaHong](../../sql/06_admin_procs_a.sql#L134) |
| `POST /api/hoa-hong/doi-muc` | Áp dụng mức hoa hồng mới từ ngày mai | [setCommissionRate](services/commission.service.js) | [a_DoiMucHoaHong](../../sql/06_admin_procs_a.sql#L141) |
| `GET /api/hoi-vien` | Tra hội viên theo mã | [findMember](services/member.service.js) | [b_TraCuuHoiVien](../../sql/02_procs_b.sql#L139) |
| `POST /api/hoi-vien/tra-cuu` | Tra cứu bằng một trong ba trường MaHV, SDT, CCCD | [findMember](services/member.service.js) | [b_TraCuuHoiVien](../../sql/02_procs_b.sql#L139) |
| `POST /api/hoi-vien/dang-ky` | Đăng ký hội viên | [registerMember](services/member.service.js) | [b_DangKyHoiVien](../../sql/02_procs_b.sql#L92) |
| `PATCH /api/hoi-vien/cap-nhat` | Sửa thông tin hội viên | [updateMember](services/member.service.js) | [b_CapNhatHoiVien](../../sql/02_procs_b.sql#L121) |
| `GET /api/hoi-vien/lich-su-diem` | Lịch sử điểm | [getPointHistory](services/member.service.js) | [b_LichSuDiem](../../sql/02_procs_b.sql#L163) |
| `GET /api/hoi-vien/sap-het-han` | Hội viên sắp hết hạn gói | [listExpiringMemberships](services/member.service.js) | [b_SapHetHan](../../sql/02_procs_b.sql#L216) |
| `GET /api/hoi-vien/lau-chua-quay-lai` | Hội viên lâu chưa quay lại | [listInactiveMembers](services/member.service.js) | [b_LauChuaQuayLai](../../sql/02_procs_b.sql#L234) |
| `GET /api/hang` | Phân bổ hạng hội viên | [getTierDistribution](services/member.service.js) | [b_ThongKeHang](../../sql/02_procs_b.sql#L254) |
| `GET /api/goi` | Danh mục gói | [listPackages](services/package.service.js) | [b_DanhMucGoi](../../sql/02_procs_b.sql#L173) |
| `POST /api/goi/them` | Thêm gói | [createPackage](services/package.service.js) | [b_ThemGoi](../../sql/02_procs_b.sql#L184) |
| `PATCH /api/goi/sua` | Sửa gói | [updatePackage](services/package.service.js) | [b_SuaGoi](../../sql/02_procs_b.sql#L200) |
| `POST /api/cong/vao` | Quét vào và ghi phiên tập | [checkIn](services/checkin.service.js) | [C_Vao](../../sql/03_gate_c.sql#L22) |
| `POST /api/cong/ra` | Quét ra và đóng phiên tập | [checkOut](services/checkin.service.js) | [C_Ra](../../sql/03_gate_c.sql#L45) |
| `GET /api/cong/hien-dien` | Danh sách đang có mặt | [listPresentMembers](services/checkin.service.js) | [C_HienDien](../../sql/03_gate_c.sql#L72) |
| `GET /api/lich-pt/trong` | Xem khung giờ trống | [getAvailableSlots](services/appointment.service.js) | [C_LichTrong](../../sql/04_pt_c.sql#L24) |
| `POST /api/lich-pt/dat` | Đặt lịch PT | [createAppointment](services/appointment.service.js) | [C_Dat](../../sql/04_pt_c.sql#L36) |
| `PATCH /api/lich-pt/huy` | Hủy lịch PT | [cancelAppointment](services/appointment.service.js) | [C_Huy](../../sql/04_pt_c.sql#L73) |
| `POST /api/lich-pt/danh-gia` | Đánh giá buổi tập | [rateAppointment](services/appointment.service.js) | [C_DanhGia](../../sql/04_pt_c.sql#L133) |
| `GET /api/lich-su-tap` | Lịch sử tập và lịch hẹn | [getTrainingHistory](services/appointment.service.js) | [C_LichSu](../../sql/04_pt_c.sql#L142) |
| `GET /api/hieu-suat-pt` | Hiệu suất PT | [getTrainerPerformance](services/appointment.service.js) | [C_HieuSuat](../../sql/04_pt_c.sql#L155) |
| `GET /api/danh-muc` | Danh mục và tồn kho | [getCatalog](services/product.service.js) | [d_DanhMuc](../../sql/03_reports_d.sql#L3) |
| `POST /api/san-pham` | Thêm sản phẩm | [saveProduct](services/product.service.js) | [d_SanPham](../../sql/02_procs_d.sql#L59) |
| `PUT /api/san-pham/:MaHM` | Thay toàn bộ thông tin sản phẩm | [saveProduct](services/product.service.js) | [d_SanPham](../../sql/02_procs_d.sql#L59) |
| `POST /api/kho` | Mở bán tại chi nhánh | [adjustStock](services/inventory.service.js) | [d_Kho](../../sql/02_procs_d.sql#L74) |
| `PATCH /api/kho/:MaCN/:MaHM` | Điều chỉnh lượng tồn theo chênh lệch | [adjustStock](services/inventory.service.js) | [d_Kho](../../sql/02_procs_d.sql#L74) |
| `DELETE /api/kho/:MaCN/:MaHM` | Ngừng bán khi tồn kho bằng 0 | [adjustStock](services/inventory.service.js) | [d_Kho](../../sql/02_procs_d.sql#L74) |
| `POST /api/thanh-toan` | Lập hóa đơn, trừ kho và cập nhật gói, điểm | [checkout](services/invoice.service.js) | [d_ThanhToan](../../sql/02_procs_d.sql#L3) |
| `GET /api/hoa-don` | Tra cứu hóa đơn | [getInvoices](services/invoice.service.js) | [d_HoaDon](../../sql/03_reports_d.sql#L12) |
| `GET /api/doanh-thu` | Doanh thu theo chi nhánh và hàng mục | [getRevenue](services/report.service.js) | [d_DoanhThu](../../sql/03_reports_d.sql#L29) |
| `GET /api/doanh-thu/theo-ky` | Doanh thu theo kỳ | [getRevenueByPeriod](services/report.service.js) | [d_DoanhThuTheoKy](../../sql/03_reports_d.sql#L47) |
| `GET /api/lap-day` | Tỷ lệ lấp đầy theo giờ | [getOccupancy](services/report.service.js) | [d_LapDay](../../sql/03_reports_d.sql#L59) |
| `POST /api/tac-vu/hoan-thanh-lich` | Hoàn thành lịch PT đến giờ | [completeAppointments](services/job.service.js) | [C_HoanThanh](../../sql/04_pt_c.sql#L91) |
| `POST /api/tac-vu/dong-phien` | Đóng phiên quá hạn | [closeExpiredVisits](services/job.service.js) | [C_DongPhienQuaHan](../../sql/03_gate_c.sql#L83) |
| `POST /api/tac-vu/dong-bo-chi-nhanh` | Đồng bộ chi nhánh nhân viên | [syncBranches](services/job.service.js) | [a_DongBoChiNhanh](../../sql/03_write_procs_a.sql#L65) |
| `POST /api/tac-vu/tinh-lai-hang` | Tính lại hạng đầu năm | [resetTiers](services/job.service.js) | [b_ResetHangDauNam](../../sql/02_procs_b.sql#L50) |
| `GET /api/so-sanh` | So sánh số trang đọc và thời gian chạy | [comparePlans](services/performance.service.js) | [x_SoSanh](../../sql/09_so_sanh.sql#L7) |
| `GET /api/so-sanh/hoa-hong` | Đối chiếu hai cách tính hoa hồng | [compareCommissions](services/performance.service.js) | [x_HoaHongSai](../../sql/09_so_sanh.sql#L53) |
