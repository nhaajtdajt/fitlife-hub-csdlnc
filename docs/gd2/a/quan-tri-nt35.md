# Module A — Quản trị NT35 và lịch sử lương

## 1. Phạm vi và quyết định owner

Branch `a/gd2-module-a-admin-procs`, nền main `49c8d8e`; tiếp tục implementation ban đầu, không làm lại. File `08_admin_procs_a.sql`, `09_admin_permissions_a.sql`, `04_admin_a.test.sql` giữ nguyên nội dung đã đạt 20 test. Audit local có trước không thuộc commit NT35. Không sửa Web, Module B/C/D, schema bốn bảng gốc hoặc procedure #51/#55.

Các quyết định bổ sung của owner ngày 22/12/2026 thay thế giới hạn lương không có lịch sử trong GĐ1 cho phạm vi NT35:

- Lương: tối đa một thay đổi tương lai đang chờ/NV; không sửa mức/ngày đầu của lịch sử hiệu lực; chỉ sửa biên kết thúc để nối/hủy lịch, theo xác nhận trước đó.
- Migration: lấy LuongCoBan hiện có từ ngày chuyển đổi, không suy diễn lương trước đó; chạy lại không tạo trùng, lỗi phải rollback toàn bộ. Không thay giá trị lương NV để làm migration qua.
- Hủy hoa hồng tương lai: lưu đủ thông tin/người/thời điểm/lý do, loại khỏi bảng hiệu lực và mở lại/nối biên trước trong cùng transaction. Không xóa/sửa mức đã hiệu lực. Lương tương lai cũng được lưu vết hủy theo cùng cơ chế.
- Hoa hồng nhận ngày tương lai và append vào đuôi mở; khác với lương, yêu cầu không giới hạn một lịch đang chờ/CN. Có thể hủy khoảng tương lai ở giữa, nối biên predecessor tới trước successor. Không chèn đè vào khoảng có ngày đầu bằng hoặc sau ngày yêu cầu; trường hợp đó bị từ chối thay vì sửa ngầm lịch đã lên.
- Không giả lập NT24 production. Tài khoản, mapping nhiều CN/Admin và danh tính PT chưa có hợp đồng triển khai thật, nên entry point mới vẫn fail-closed.

NT35 **chưa chuyển PASS toàn tiêu chí**: có bằng chứng chức năng mới nhưng NT24 thật, facade cho legacy transfer/report, vận hành lương và C thật còn cần nghiệm thu.

## 2. File và thứ tự cài đặt

| File | Vai trò |
|---|---|
| [01_tables_a.sql](../../../sql/01_tables_a.sql) | Bốn bảng gốc, không đổi |
| [02_procs_a.sql](../../../sql/02_procs_a.sql), [03_write_procs_a.sql](../../../sql/03_write_procs_a.sql), [05_permissions_a.sql](../../../sql/05_permissions_a.sql) | Báo cáo/điều chuyển/sync CN và role cũ, không đổi; C cần bảng lịch theo hợp đồng |
| [07_salary_history_a.sql](../../../sql/07_salary_history_a.sql) | Ba bảng bổ sung; chạy lại không xóa/ghi đè dữ liệu đã có |
| [08_admin_procs_a.sql](../../../sql/08_admin_procs_a.sql), [09_admin_permissions_a.sql](../../../sql/09_admin_permissions_a.sql) | Phần độc lập đã đạt 20 test, giữ nguyên |
| [10_history_admin_procs_a.sql](../../../sql/10_history_admin_procs_a.sql), [11_history_permissions_a.sql](../../../sql/11_history_permissions_a.sql) | Migration, tiếp nhận, sync và lịch lương/hoa hồng; role opt-in mới |
| [04_admin_a.test.sql](../../../sql/tests/04_admin_a.test.sql) | Nguyên 20 test đầu, không chạy trên DB dự án |
| [05_history_admin_a.test.sql](../../../sql/tests/05_history_admin_a.test.sql), [05_history_concurrency_a.ps1](../../../sql/tests/05_history_concurrency_a.ps1) | Test mới và hai session; mọi mock/trigger tiêm lỗi chỉ thuộc test |
| [04_admin_a.test.ps1](../../../sql/tests/04_admin_a.test.ps1) | Runner DB mới, preflight Express 2022/bộ nhớ, expected/actual JSON |
| [Invoke-ALuongSync.ps1](../../../sql/ops/Invoke-ALuongSync.ps1) | Entry vận hành sync lương, tái dùng log/retry script CN; không tự cài task |

Script schema bổ sung kiểm tra tồn tại để tránh tạo lại; không phải công cụ tự sửa schema khác định nghĩa. Quản trị cần kiểm tra metadata/migration version trước khi triển khai trên DB có thay đổi ngoài repository. Không đưa vào production trong task này.

## 3. Schema bổ sung và migration

| Bảng | Thuộc tính / ràng buộc | Ý nghĩa |
|---|---|---|
| LICH_SU_LUONG | MaLSL INT IDENTITY PK; MaNV INT NOT NULL FK NV NO ACTION; MucLuong BIGINT NOT NULL CHECK >=0; NgayBatDau DATE NOT NULL; NgayKetThuc DATE NULL, CHECK cuối >= đầu; UNIQUE(MaNV,NgayBatDau) | Khoảng ngày gồm hai biên, cuối NULL là mở. UQ không tự chống mọi overlap; procedure/permission bảo vệ writer |
| A_LUONG_CHUYEN_DOI | Ma INT PK CHECK =1; NgayChuyenDoi DATE NOT NULL | Ghi ngày chuyển đổi duy nhất, không dùng ngày hệ thống mới để tạo lại baseline khi chạy lại |
| A_LICH_SU_HUY | MaHuy BIGINT IDENTITY PK; Loai Salary/Commission; MaLich INT; MaNV hoặc MaCN theo loại; MucTien BIGINT >=0; hai ngày DATE; NguoiThucHien NVARCHAR(128); ThoiDiemUtc DATETIME2(7); LyDo NVARCHAR(500), bắt buộc | Bản lưu đầy đủ của khoảng chưa hiệu lực đã hủy; không FK tới dòng đã bị loại khỏi bảng hiệu lực. ID vẫn được giữ để truy xuất; không mở API sửa/xóa audit |

Migration `a_KhoiTaoLichSuLuong @NgayChuyenDoi DATE` chỉ cho **lần đầu bằng hôm nay** theo giờ nghiệp vụ; không cho backdate bằng lương hiện tại. Nó snapshot toàn bộ hồ sơ NV đã có, kể cả hồ sơ giữ lại sau nghỉ việc, để cột lương không có ý nghĩa hồi tố trước ngày chuyển đổi. Baseline không khẳng định nhân viên còn đi làm/được trả lương tại ngày đó. Lần đầu yêu cầu bảng lịch sử lương trống; khóa migration rồi các NV tăng dần, kiểm tra mức lương không NULL/âm, INSERT lịch sử và marker nguyên tử. LuongCoBan được giữ nguyên. Chạy lại cùng ngày chuyển đổi là verification-only, không duplicate, không tự thêm baseline cho NV đi qua đường nhập không hợp lệ; thiếu lịch sử sau migration sẽ lỗi.

`a_TiepNhanNhanVien` chỉ dùng sau conversion; tạo NV + LSCT đầu hôm nay + mức lương đầu hôm nay trong một transaction. Mã IDENTITY mới chưa lộ cho writer khác trước commit; sau tạo mã, procedure lấy khóa PT của mã đó trước ghi các lịch sử. Chức vụ cố định, không có cột chỉnh CN/lương bằng form thông tin thường.

## 4. Procedure và contract

### 4.1. Phần độc lập giữ nguyên

| Procedure | Input | Output / quy tắc |
|---|---|---|
| a_TraCuuChiNhanh | MaCN INT | Bảy cột CN; Branch.Read |
| a_ThemChiNhanh | Tên/địa chỉ/SĐT, giờ TIME(0), sức chứa INT | Mã IDENTITY mới, không nhận PK từ caller |
| a_CapNhatChiNhanh | MaCN và trường thông tin | Giữ PK; kiểm tra giờ/sức chứa/độ dài; từ chối giờ mới làm lịch Đã đặt mất hợp lệ |
| a_TraCuuNhanVien | MaNV INT | Hồ sơ gồm LuongCoBan **bản lưu**; không coi lương cached chưa sync là lương hiệu lực |
| a_CapNhatThongTinNhanVien | MaNV, HoTen, SDT | Chỉ sửa tên/SĐT, không nhận lương/chức vụ/CN; có một giai đoạn công tác hôm nay |
| a_TraCuuLichSuCongTac | MaNV, Ngay tùy chọn | Lịch sử có thứ tự, phát hiện nhiều khoảng tại ngày cụ thể |
| a_NghiViecNhanVien | MaNV | Đóng D, hiệu lực D+1, giữ cache trong D; PT còn lịch Đã đặt từ D+1 thì lỗi 52014 và lịch vướng; không tự hủy lịch |

Input tên/địa chỉ/SĐT rộng để reject quá dài trước khi bị cắt; kiểu cột không đổi. Không đặt regex mới, không có DELETE CN/NV hoặc đổi chức vụ. Không thêm một đường điều chuyển khác: dùng procedure cũ qua facade NT24 sau này.

### 4.2. Phần bổ sung

| Procedure | Input | Output / validation chính |
|---|---|---|
| a_KhoiTaoLichSuLuong | NgayChuyenDoi DATE | Ngày conversion; quy tắc mục 3; Salary.Migrate |
| a_TiepNhanNhanVien | HoTen, SDT, ChucVu, LuongCoBan BIGINT, MaCN | MaNV/ngày đầu; đủ trường, đúng miền, CN tồn tại; rollback ba INSERT |
| a_TraCuuLichSuLuong | MaNV | Toàn bộ lịch sử có thứ tự, không bao gồm khoảng đã chuyển sang audit hủy |
| a_LenLichLuong | MaNV, MucLuong BIGINT, NgayBatDau DATE | MaLSL/ngày đầu; mức >=0, tương lai, NV có một giai đoạn công tác hôm nay, lịch sử hiện tại duy nhất, không overlap, không lịch lương thứ hai đang chờ; đóng predecessor ngày trước lịch mới |
| a_HuyLichLuong | MaNV, MaLSL, LyDo | Mã đã hủy; chỉ tương lai, audit + DELETE tương lai + nối biên; từ chối khoảng hiệu lực |
| a_DongBoLuongHienTai | Không có ngày caller chọn | NgayDongBo/SoDongThayDoi; cần mỗi NV có đúng một khoảng hôm nay, chỉ ghi giá trị khác, lỗi rollback cả batch |
| a_TraCuuLuongHienTai | MaNV | LuongHieuLuc từ lịch sử, LuongLuuSan từ NV, NgayNghiepVu, DaDongBo; từ chối thiếu/chồng khoảng |
| a_TraCuuLichSuMucHoaHong | MaCN | Các mức còn thuộc bảng hiệu lực, có thứ tự |
| a_LenLichMucHoaHong | MaCN, MucHoaHongMoiBuoi BIGINT, NgayBatDau DATE | Mã/ngày đầu; >=0, tương lai, hiện tại duy nhất, không overlap, append sau ngày đầu của đuôi mở |
| a_HuyLichMucHoaHong | MaCN, MaHHCN, LyDo | Mã hủy; audit đầy đủ rồi loại tương lai; nối predecessor tới cuối khoảng bị hủy, giữ nguyên successor nếu có |

Không có endpoint sửa mức/ngày đầu lịch sử hiệu lực hoặc xóa dữ liệu hiệu lực. Sửa biên cuối là ngoại lệ owner đã duyệt. Hủy future giữ người/thời gian UTC và lý do, cùng transaction; user identity lấy từ SESSION_CONTEXT `UserId` mà NT24 đã xác thực, không nhận từ input nghiệp vụ. NT24 cần chốt UserId là định danh biểu diễn được trong NVARCHAR(128); không dùng giá trị test làm identity production.

## 5. Transaction, concurrency và lương hiện tại

Tất cả mutation: transaction độc lập, XACT_ABORT, TRY/CATCH, SERIALIZABLE, rollback toàn bộ. NV dùng đúng `FitLife:PT:{MaNV}`, Exclusive/Transaction/public/5000ms trước đọc kiểm tra; batch migration/sync khóa tăng dần. CN dùng `FitLife:A:Branch:{MaCN}` để tuần tự hóa các writer mức mới và hủy mức. Helper không GRANT riêng cho app. C phải tiếp tục áp dụng protocol chung, không coi app lock chỉ ở A là hết race tích hợp.

Lịch sử lương là **nguồn chính theo ngày**, LuongCoBan là bản lưu tương thích. Lên lịch không đổi lương hiện tại, sync chỉ đổi sau khi khoảng có hiệu lực. Đồng hồ không tự tạo transaction lúc nửa đêm: cần task 00:00 Asia/Ho_Chi_Minh, chạy bù/retry/log theo vận hành. Không tuyên bố cache luôn tức thời khi task chưa chạy hoặc lỗi. `a_TraCuuLuongHienTai` trả giá trị từ nguồn chính và cờ cache; facade/Web phải dùng giá trị này khi cần lương hiện tại chính xác, không dùng LuongCoBan cũ như nguồn thứ hai. File 08 được giữ nguyên nên API tra hồ sơ vẫn chứa cột cached có ý nghĩa được ghi rõ.

Script sync mới tái dùng engine log/retry CN, Windows Integrated Security, TLS certificate verification. Nó gọi interface `dbo.nt24_InitializeSalaryService` trước sync để adapter thật thiết lập danh tính service dựa trên principal được cấp; không có UserId/Role input và không cài initializer giả. Đây là **dependency đề xuất cần NT24 review**, chưa có implementation thật, script sẽ thất bại nếu thiếu initializer. Task chưa được cài; script kế thừa ba retry/60 giây cho lỗi tạm thời đã liệt kê, lỗi khóa mới 52003 chưa nằm trong danh sách retry nên dừng và cần vận hành xử lý/chạy lại. Không hạ TLS hoặc tự gán account để làm demo thành công.

Nghỉ việc không tự hủy lịch lương tương lai hoặc biến sync thành tính payroll; các quy tắc lương sau nghỉ chưa được owner chỉ định. Mức hoa hồng đầu tiên cho CN mới vẫn là setup cần được kiểm soát, không tự chọn tiền/ngày mặc định khi thêm CN. Khi chưa có mức hiện tại, lên lịch sẽ fail thay vì dựng lịch sử giả. Đổi giờ CN cần C kiểm tra cùng transaction/protocol phù hợp; chưa nghiệm thu race cập nhật giờ–đặt lịch C thật.

## 6. NT24 và ma trận quyền

Mọi entry point mới gọi `dbo.nt24_AuthorizeA @Operation NVARCHAR(40),@MaCN INT=NULL,@MaNV INT=NULL,@Allowed BIT OUTPUT`. Provider chưa có thì lỗi 52000; không Allowed=1 thì 52001. Provider phải dùng danh tính đáng tin từ SESSION_CONTEXT, lookup bảng tài khoản và phân công **mỗi lần gọi**; không lưu danh sách CN trong context. Superadmin chỉ quản trị CN/tài khoản, không xem PT; Branch Admin quản trị nhiều CN được phân công; PT chỉ xem chính mình. Không tự thêm bảng mapping/auth hoặc API tài khoản của Superadmin trong NT35.

| Role opt-in | EXEC | Giới hạn |
|---|---|---|
| a_admin_operator | Các thao tác quản trị mới, tiếp nhận, lịch lương/mức | Adapter phân biệt Superadmin/Branch Admin; role không chứng minh danh tính; không gán user thật |
| a_pt_reader | Hồ sơ/lịch sử công tác/lịch sử lương/lương hiệu lực | Adapter kiểm tra PT self-only |
| a_salary_service | Conversion và sync lương | Adapter/initializer service thật chưa có; không tự cấp cho Admin hoặc PT |
| Hai role mới của 09 | DENY legacy report/transfer/sync CN | Các procedure cũ chưa enforce baseline NT24 mới; cần facade được review, không sửa chúng trong task này |
| Các role nêu trong 11 | DENY DML lịch sử lương/marker/audit; service DENY DML bốn bảng gốc | Ownership chain cho phép SP hợp lệ; không cấp SELECT bảng hoặc EXEC helpers |

Role cũ a_personnel_operator/a_sync_operator giữ nguyên cho regression #55; không coi chúng là tài khoản Branch Admin mới. Kết quả quyền NT35 dùng database user thử nghiệm và provider mock **chỉ trong DB test**, chưa chứng minh Web/NT24 production hoặc mapping thật. Không có trigger sản phẩm; trigger tiêm lỗi/delay chỉ tồn tại trong test rồi được gỡ.

## 7. Kiểm thử thực tế

Chạy: `pwsh -NoProfile -File sql/tests/04_admin_a.test.ps1`. Runner kiểm tra Express 2022/bộ nhớ trước tạo DB; không xóa/ghi đè dữ liệu dự án. Mock C sáu cột, provider/mapping mock và quyền user không login chỉ trong DB FitLife_A35_Test_*.

| Nhóm | Kết quả | Bằng chứng |
|---|---|---|
| 20 test ban đầu | 20 PASS, giữ nguyên cả mã test | 04_admin_a.test.sql; so hash file trước/sau |
| Test mới NT35 | 33 PASS | Migration/rollback, reception, lịch lương, hủy/audit, overlap, quyền, hai session, timeout/release, cache và report cũ |
| Tổng NT35 | **53 PASS, 0 FAIL** | SQL Server 2022 Express 16.0.1000.6; DB `FitLife_A35_Test_75b6a90b`; `%TEMP%/fitlife-a35-history-current.json` |
| Regression #55 (gồm 29 baseline #51) | **69 PASS, 0 FAIL** | DB `FitLife_A55_Test_96309d04`, `%TEMP%/fitlife-a55-results.json`; không cộng 29 lần nữa |
| Regression #59 sau cài schema 07 | **21 PASS, 0 FAIL** | Hai Realistic + hai Large trên DB mới; `%TEMP%/fitlife-a35-seed-regression.json`; generator/validation cũ không đổi |
| Regression #43 | DDL/metadata/valid cases đạt; **25 ca từ chối đúng kỳ vọng** | DB `FitLife_A35_DDL_61e06bfc`; `%TEMP%/fitlife-a35-ddl-results.json`; test chỉ đổi USE sang DB riêng và mở rộng SQLCMD include |

Không cộng các nhóm test thành tỷ lệ hoàn tất toàn hệ thống. Regression #59 không phải benchmark; không bật IO/TIME hoặc lấy thời gian sinh làm bằng chứng cải thiện. #47/#51 được đối chiếu semantics: CN theo NgayTap, mỗi MaLH một lần, trạng thái 2, bất thường/subtotal, ngày hai biên và D+1 giữ nguyên. Procedure report/transfer/schema gốc có Git blob nguyên vẹn so với main.

Hai Admin lên lương cùng NV: session đầu giữ khóa trong thao tác INSERT có delay fixture; session sau chờ rồi bị 52109, chỉ một future tồn tại. Hai Admin lên mức cùng CN/ngày: session sau bị 52111, không tạo duplicate/overlap. Timeout 52003 để trạng thái bảng/audit/marker nguyên vẹn và transaction đóng; rollback holder cho phép lấy lại khóa. Race thật với C chưa được thử.

Các lỗi harness đã sửa trước lần đầy đủ: APPLOCK_TEST cần ngữ cảnh transaction, sp_getapplock trả 0 hoặc 1 đều là thành công, ADO.NET cần tách GO khi cài schema. Không giảm assertion hoặc thay đổi nghiệp vụ để test qua.

### 7.1. Expected/actual — nguyên 20 test đầu

| Test | Expected | Actual | Result |
|---|---|---|---|
| Missing NT24 fails closed | 52000;0;0 | 52000;0;0 | PASS |
| Create branch persists fields | 1;90 | 1;90 | PASS |
| Invalid branch hours rollback | 52005;unchanged=1;tx=0 | 52005;unchanged=1;tx=0 | PASS |
| Invalid branch capacity rollback | 52005;unchanged=1;tx=0 | 52005;unchanged=1;tx=0 | PASS |
| Oversize name rejected before truncation | 52005;unchanged=1;tx=0 | 52005;unchanged=1;tx=0 | PASS |
| Superadmin cannot read PT | 52001;unchanged=1;tx=0 | 52001;unchanged=1;tx=0 | PASS |
| Update branch fields and preserve id | CN1 NEW;110 | CN1 NEW;110 | PASS |
| Update only name and phone | PT1 NEW;TEST-NEW;PT;12000000;1;1 | PT1 NEW;TEST-NEW;PT;12000000;1;1 | PASS |
| BranchAdmin cannot update unassigned branch | 52001;unchanged=1;tx=0 | 52001;unchanged=1;tx=0 | PASS |
| BranchAdmin cannot read unassigned PT | 52001;unchanged=1;tx=0 | 52001;unchanged=1;tx=0 | PASS |
| PT cannot read another PT | 52001;unchanged=1;tx=0 | 52001;unchanged=1;tx=0 | PASS |
| PT cannot edit own name via admin operation | 52001;unchanged=1;tx=0 | 52001;unchanged=1;tx=0 | PASS |
| Retirement refuses future PT booking | 52014;unchanged=1;tx=0 | 52014;unchanged=1;tx=0 | PASS |
| New hours cannot invalidate booking | 52008;unchanged=1;tx=0 | 52008;unchanged=1;tx=0 | PASS |
| Non-PT retirement closes D and keeps cache in D | 1;1;1 | 1;1;1 | PASS |
| Repeated retirement refused unchanged | 52013;unchanged=1;tx=0 | 52013;unchanged=1;tx=0 | PASS |
| Revoked branch assignment is effective immediately | 52001;unchanged=1;tx=0 | 52001;unchanged=1;tx=0 | PASS |
| Untrusted role context ignored by fixture adapter | 52001;unchanged=1;tx=0 | 52001;unchanged=1;tx=0 | PASS |
| PT execute ownership chain and DML denial | 1;229 | 1;229 | PASS |
| Admin execute ownership chain and salary DML denial | PT1 ROLE;12000000;229 | PT1 ROLE;12000000;229 | PASS |


### 7.2. Expected/actual — test mới

| Test | Expected | Actual | Result |
|---|---|---|---|
| Migration downstream failure rolls back baseline rows | 52912;unchanged=1;tx=0 | 52912;unchanged=1;tx=0 | PASS |
| Migration invalid salary rolls back all | 52103;unchanged=1;tx=0 | 52103;unchanged=1;tx=0 | PASS |
| Migration baseline uses existing values and conversion day | 3;3 | 3;3 | PASS |
| Migration repeat is idempotent | 3;1 | 3;1 | PASS |
| Migration refuses a different date | 52102;unchanged=1;tx=0 | 52102;unchanged=1;tx=0 | PASS |
| Reception creates employee work and salary | 1;1;1 | 1;1;1 | PASS |
| Reception invalid salary leaves no data | 52105;unchanged=1;tx=0 | 52105;unchanged=1;tx=0 | PASS |
| Schedule salary joins boundaries and preserves current salary | 2;1;12000000 | 2;1;12000000 | PASS |
| Second future salary refused | 52109;unchanged=1;tx=0 | 52109;unchanged=1;tx=0 | PASS |
| Salary start today refused | 52107;unchanged=1;tx=0 | 52107;unchanged=1;tx=0 | PASS |
| Cancel salary archives and reopens predecessor | 1;1 | 1;1 | PASS |
| Effective salary cannot be cancelled | 52114;unchanged=1;tx=0 | 52114;unchanged=1;tx=0 | PASS |
| Salary overlap rejected without repair | 52108;unchanged=1;tx=0 | 52108;unchanged=1;tx=0 | PASS |
| Salary sync follows effective history | 16000000;16000000 | 16000000;16000000 | PASS |
| Salary rerun keeps consistent values | 0 | 0 | PASS |
| Commission schedule preserves effective rate | 2;100000;150000 | 2;100000;150000 | PASS |
| Commission duplicate or out of order refused | 52111;unchanged=1;tx=0 | 52111;unchanged=1;tx=0 | PASS |
| Commission audit contains full values and identity | 1;1 | 1;1 | PASS |
| Effective commission cannot be cancelled | 52114;unchanged=1;tx=0 | 52114;unchanged=1;tx=0 | PASS |
| Audit and cancel roll back after downstream failure | 52910;unchanged=1;tx=0 | 52910;unchanged=1;tx=0 | PASS |
| Reception rolls back employee work and salary | 52911;unchanged=1;tx=0 | 52911;unchanged=1;tx=0 | PASS |
| Service EXEC succeeds salary DML denied | 229 | 229 | PASS |
| Admin history EXEC succeeds audit DELETE denied | 229 | 229 | PASS |
| Sync refuses salary overlap without partial cache writes | 52106;unchanged=1;tx=0 | 52106;unchanged=1;tx=0 | PASS |
| Salary two Admins serialized and rechecked | 52109;2;1 | 52109;2;1 | PASS |
| Commission two Admins serialized and rechecked | 52111;2;1 | 52111;2;1 | PASS |
| Effective salary read identifies stale cache | 16000000;1;False | 16000000;1;False | PASS |
| Salary synchronization only changes stale rows and reruns safely | 1;0 | 1;0 | PASS |
| Legacy commission report uses effective rate and excludes cancelled session | 2;270000;False;2 | 2;270000;False;2 | PASS |
| Salary extension DDL rerun preserves data | 5 | 5 | PASS |
| Salary lock timeout leaves all data unchanged | 52003;unchanged=1;tx=0 | 52003;unchanged=1;tx=0 | PASS |
| Employee lock released after holder rollback | True | True | PASS |
| Cancel middle future commission preserves successor and contiguous coverage | 3;1 | 3;1 | PASS |

## 8. Bàn giao và tiêu chí còn chờ

Đủ bằng chứng chức năng tại DB test cho phần quản trị mới, migration idempotent/rollback, lương hiện tại và tương lai, một pending salary/NV, hủy giữ audit, hoa hồng tương lai, báo cáo cũ sau thay mức, quyền user thường và hai session Admin.

Chưa đủ để đổi NT35 toàn tiêu chí sang PASS: provider/mapping/service initializer NT24 thật chưa có; facade giới hạn quyền cho transfer/report cũ chưa triển khai; chưa tích hợp C thật hoặc nghiệm thu scheduler/TLS/account; chưa bổ sung điều chuyển non-PT vì owner yêu cầu sử dụng procedure điều chuyển hiện tại. Non-PT, mức đầu CN mới, chính sách lương sau nghỉ và số CN vượt bộ seed 12 cần owner xác nhận phạm vi demo, không tự tạo nghiệp vụ khác.

Thay đổi là mở rộng schema được owner yêu cầu; #59 generator vẫn sinh bốn bảng gốc, conversion phải chạy sau seed và trước tiếp nhận. Dữ liệu test ngày tham chiếu quá khứ không được tự backfill salary quá khứ bằng mức hiện tại. Chỉ chuẩn bị PR `Refs #80`; không merge hoặc đóng issue, không triển khai production. Audit local có trước vẫn ngoài commit.
