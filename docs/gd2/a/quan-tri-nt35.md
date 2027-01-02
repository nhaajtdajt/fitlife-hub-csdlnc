# Module A — Quản trị NT35 và lịch sử lương

## 1. Phạm vi và quyết định owner

Branch `a/gd2-module-a-admin-procs`, nền main `49c8d8e`; bản review ban đầu `3d18c3e`. Bản sửa R01–R06 kế thừa implementation và 53 expected/actual cũ. File 08 được sửa contract đọc lương và điều kiện nghỉ việc; test 04 chỉ đổi cấu trúc bảng nhận kết quả hồ sơ cho contract mới, giữ nguyên 20 assertion. File 03 chỉ sửa thứ tự khóa batch đồng bộ CN; contract điều chuyển, đồng bộ CN và báo cáo hoa hồng giữ nguyên. Audit local có trước không thuộc commit. Không sửa Web, Module B/C/D hoặc schema bốn bảng gốc.

Các quyết định bổ sung của owner ngày 22/12/2026 thay thế giới hạn lương không có lịch sử trong GĐ1 cho phạm vi NT35:

- Lương: tối đa một thay đổi tương lai đang chờ/NV; không sửa mức/ngày đầu của lịch sử hiệu lực; chỉ sửa biên kết thúc để nối/hủy lịch, theo xác nhận trước đó.
- Migration: lấy LuongCoBan hiện có từ ngày chuyển đổi, không suy diễn lương trước đó; chạy lại không tạo trùng, lỗi phải rollback toàn bộ. Không thay giá trị lương NV để làm migration qua.
- Hủy hoa hồng tương lai: lưu đủ thông tin/người/thời điểm/lý do, loại khỏi bảng hiệu lực và mở lại/nối biên trước trong cùng transaction. Không xóa/sửa mức đã hiệu lực. Lương tương lai cũng được lưu vết hủy theo cùng cơ chế.
- Hoa hồng nhận ngày tương lai và append vào đuôi mở; khác với lương, yêu cầu không giới hạn một lịch đang chờ/CN. Có thể hủy khoảng tương lai ở giữa, nối biên predecessor tới trước successor. Không chèn đè vào khoảng có ngày đầu bằng hoặc sau ngày yêu cầu; trường hợp đó bị từ chối thay vì sửa ngầm lịch đã lên.
- Không giả lập NT24 production. Tài khoản, mapping nhiều CN/Admin và danh tính PT chưa có hợp đồng triển khai thật, nên entry point mới vẫn fail-closed.
- Nghỉ việc: không lên lịch lương có ngày đầu bằng hoặc sau ngày nghỉ đã hẹn. Nếu lương tương lai đã chờ, Admin phải hủy rõ ràng trước khi hẹn nghỉ sớm hơn; không tự xóa/hủy lịch lương. D+1 giữ nguyên.
- Retry lương: tối đa **3 attempt tổng cộng**; đồng bộ CN giữ baseline **4 attempt**. Khoảng chờ 60 giây, theo xác nhận của owner.

NT35 **chưa chuyển PASS toàn tiêu chí**: có bằng chứng chức năng mới nhưng NT24 thật, facade cho legacy transfer/report, vận hành lương và C thật còn cần nghiệm thu.

## 2. File và thứ tự cài đặt

| File | Vai trò |
|---|---|
| [01_tables_a.sql](../../../sql/01_tables_a.sql) | Bốn bảng gốc, không đổi |
| [02_procs_a.sql](../../../sql/02_procs_a.sql), [03_write_procs_a.sql](../../../sql/03_write_procs_a.sql), [05_permissions_a.sql](../../../sql/05_permissions_a.sql) | Báo cáo, điều chuyển và role cũ giữ nguyên; sync CN sửa thứ tự khóa để không tái tạo vòng chờ với writer mới; C cần bảng lịch theo hợp đồng |
| [07_salary_history_a.sql](../../../sql/07_salary_history_a.sql) | Ba bảng bổ sung; chạy lại không xóa/ghi đè dữ liệu đã có |
| [08_admin_procs_a.sql](../../../sql/08_admin_procs_a.sql), [09_admin_permissions_a.sql](../../../sql/09_admin_permissions_a.sql) | Hồ sơ trả lương hiệu lực/cache rõ ràng, nghỉ việc kiểm tra lịch lương; quyền giữ nguyên |
| [10_history_admin_procs_a.sql](../../../sql/10_history_admin_procs_a.sql), [11_history_permissions_a.sql](../../../sql/11_history_permissions_a.sql) | Migration, tiếp nhận, sync và lịch lương/hoa hồng; role opt-in mới |
| [04_admin_a.test.sql](../../../sql/tests/04_admin_a.test.sql) | Giữ 20 assertion đầu; bảng nhận hồ sơ được cập nhật theo output mới; không chạy trên DB dự án |
| [05_history_admin_a.test.sql](../../../sql/tests/05_history_admin_a.test.sql), [05_history_concurrency_a.ps1](../../../sql/tests/05_history_concurrency_a.ps1) | Test mới và hai session; mọi mock/trigger tiêm lỗi chỉ thuộc test |
| [04_admin_a.test.ps1](../../../sql/tests/04_admin_a.test.ps1) | Runner DB mới, preflight Express 2022/bộ nhớ, expected/actual JSON |
| [Invoke-ALuongSync.ps1](../../../sql/ops/Invoke-ALuongSync.ps1), [AChiNhanhSync.Functions.psm1](../../../sql/ops/AChiNhanhSync.Functions.psm1) | Entry lương import module function, không dot-source entry CN; không tự cài task |
| [06_review_fixes_a.test.sql](../../../sql/tests/06_review_fixes_a.test.sql), [06_review_fixes_concurrency_a.ps1](../../../sql/tests/06_review_fixes_concurrency_a.ps1), [06_salary_ops_entry_a.ps1](../../../sql/tests/06_salary_ops_entry_a.ps1) | Migration sai, contract lương, nghỉ việc, hai session và child process thực thi entry PowerShell |

Script schema bổ sung kiểm tra tồn tại để tránh tạo lại; không phải công cụ tự sửa schema khác định nghĩa. Quản trị cần kiểm tra metadata/migration version trước khi triển khai trên DB có thay đổi ngoài repository. Không đưa vào production trong task này.

## 3. Schema bổ sung và migration

| Bảng | Thuộc tính / ràng buộc | Ý nghĩa |
|---|---|---|
| LICH_SU_LUONG | MaLSL INT IDENTITY PK; MaNV INT NOT NULL FK NV NO ACTION; MucLuong BIGINT NOT NULL CHECK >=0; NgayBatDau DATE NOT NULL; NgayKetThuc DATE NULL, CHECK cuối >= đầu; UNIQUE(MaNV,NgayBatDau) | Khoảng ngày gồm hai biên, cuối NULL là mở. UQ không tự chống mọi overlap; procedure/permission bảo vệ writer |
| A_LUONG_CHUYEN_DOI | Ma INT PK CHECK =1; NgayChuyenDoi DATE NOT NULL | Ghi ngày chuyển đổi duy nhất, không dùng ngày hệ thống mới để tạo lại baseline khi chạy lại |
| A_LICH_SU_HUY | MaHuy BIGINT IDENTITY PK; Loai Salary/Commission; MaLich INT; MaNV hoặc MaCN theo loại; MucTien BIGINT >=0; hai ngày DATE; NguoiThucHien NVARCHAR(128); ThoiDiemUtc DATETIME2(7); LyDo NVARCHAR(500), bắt buộc | Bản lưu đầy đủ của khoảng chưa hiệu lực đã hủy; không FK tới dòng đã bị loại khỏi bảng hiệu lực. ID vẫn được giữ để truy xuất; không mở API sửa/xóa audit |

Migration `a_KhoiTaoLichSuLuong @NgayChuyenDoi DATE` chỉ cho **lần đầu bằng hôm nay** theo giờ nghiệp vụ; không cho backdate bằng lương hiện tại. Nó snapshot toàn bộ hồ sơ NV đã có, kể cả hồ sơ giữ lại sau nghỉ việc, để cột lương không có ý nghĩa hồi tố trước ngày chuyển đổi. Baseline không khẳng định nhân viên còn đi làm/được trả lương tại ngày đó. Lần đầu yêu cầu bảng lịch sử lương trống; khóa migration rồi các NV tăng dần, kiểm tra mức lương không NULL/âm, INSERT lịch sử và marker nguyên tử. LuongCoBan được giữ nguyên. Chạy lại cùng ngày chuyển đổi là verification-only, không duplicate, không tự thêm baseline cho NV đi qua đường nhập không hợp lệ; thiếu lịch sử sau migration sẽ lỗi.

`a_TiepNhanNhanVien` chỉ dùng sau conversion; tạo NV + LSCT đầu hôm nay + mức lương đầu hôm nay trong một transaction. Mã IDENTITY mới chưa lộ cho writer khác trước commit; sau tạo mã, procedure lấy khóa PT của mã đó trước ghi các lịch sử. Chức vụ cố định, không có cột chỉnh CN/lương bằng form thông tin thường.

Verification kiểm tra toàn bộ NV, không chỉ sự tồn tại một dòng lịch sử: tiền/ngày hợp lệ, đúng một khoảng hôm nay, không chồng và không đứt chuỗi đã quản lý. Ngày đầu phải bằng ngày conversion với NV có trước, hoặc ngày tiếp nhận nếu vào sau conversion (lấy mốc lớn hơn giữa conversion và ngày công tác đầu). Không có lịch sử công tác để đối chiếu cũng là lỗi 52103. Mọi kiểm tra áp dụng cả lần đầu trước commit và lần chạy lại; sai thì rollback, không tự nối/sinh lịch sử hoặc sửa tiền.

## 4. Procedure và contract

### 4.1. Chi nhánh, hồ sơ và công tác

| Procedure | Input | Output / quy tắc |
|---|---|---|
| a_TraCuuChiNhanh | MaCN INT | Bảy cột CN; Branch.Read |
| a_ThemChiNhanh | Tên/địa chỉ/SĐT, giờ TIME(0), sức chứa INT | Mã IDENTITY mới, không nhận PK từ caller |
| a_CapNhatChiNhanh | MaCN và trường thông tin | Giữ PK; kiểm tra giờ/sức chứa/độ dài; từ chối giờ mới làm lịch Đã đặt mất hợp lệ |
| a_TraCuuNhanVien | MaNV INT | 10 cột theo contract mục 5.1; lương hiệu lực từ lịch sử, cache có tên riêng và trạng thái cảnh báo |
| a_CapNhatThongTinNhanVien | MaNV, HoTen, SDT | Chỉ sửa tên/SĐT, không nhận lương/chức vụ/CN; có một giai đoạn công tác hôm nay |
| a_TraCuuLichSuCongTac | MaNV, Ngay tùy chọn | Lịch sử có thứ tự, phát hiện nhiều khoảng tại ngày cụ thể |
| a_NghiViecNhanVien | MaNV | Đóng D, hiệu lực D+1, giữ cache trong D; PT còn lịch Đã đặt từ D+1 lỗi 52014; lương chờ từ D+1 lỗi 52119, phải hủy rõ ràng trước; không tự hủy lịch |

Input tên/địa chỉ/SĐT rộng để reject quá dài trước khi bị cắt; kiểu cột không đổi. Không đặt regex mới, không có DELETE CN/NV hoặc đổi chức vụ. Không thêm một đường điều chuyển khác: dùng procedure cũ qua facade NT24 sau này.

### 4.2. Phần bổ sung

| Procedure | Input | Output / validation chính |
|---|---|---|
| a_KhoiTaoLichSuLuong | NgayChuyenDoi DATE | Ngày conversion; quy tắc mục 3; Salary.Migrate |
| a_TiepNhanNhanVien | HoTen, SDT, ChucVu, LuongCoBan BIGINT, MaCN | MaNV/ngày đầu; đủ trường, đúng miền, CN tồn tại; rollback ba INSERT |
| a_TraCuuLichSuLuong | MaNV | Toàn bộ lịch sử có thứ tự, không bao gồm khoảng đã chuyển sang audit hủy |
| a_LenLichLuong | MaNV, MucLuong BIGINT, NgayBatDau DATE | MaLSL/ngày đầu; mức >=0, tương lai, NV có một giai đoạn công tác hôm nay và đúng một giai đoạn tại ngày lương mới (không có thì 52118), lịch sử hiện tại duy nhất, không overlap, không lịch lương thứ hai đang chờ; đóng predecessor ngày trước lịch mới |
| a_HuyLichLuong | MaNV, MaLSL, LyDo | Mã đã hủy; chỉ tương lai, audit + DELETE tương lai + nối biên; từ chối khoảng hiệu lực |
| a_DongBoLuongHienTai | Không có ngày caller chọn | NgayDongBo/SoDongThayDoi; cần mỗi NV có đúng một khoảng hôm nay, chỉ ghi giá trị khác, lỗi rollback cả batch |
| a_TraCuuLuongHienTai | MaNV | 6 cột theo mục 5.1; thiếu/chồng khoảng trả NULL lương hiệu lực và trạng thái MISSING/OVERLAP, không fallback cache |
| a_TraCuuLichSuMucHoaHong | MaCN | Các mức còn thuộc bảng hiệu lực, có thứ tự |
| a_LenLichMucHoaHong | MaCN, MucHoaHongMoiBuoi BIGINT, NgayBatDau DATE | Mã/ngày đầu; >=0, tương lai, hiện tại duy nhất, không overlap, append sau ngày đầu của đuôi mở |
| a_HuyLichMucHoaHong | MaCN, MaHHCN, LyDo | Mã hủy; audit đầy đủ rồi loại tương lai; nối predecessor tới cuối khoảng bị hủy, giữ nguyên successor nếu có |

Không có endpoint sửa mức/ngày đầu lịch sử hiệu lực hoặc xóa dữ liệu hiệu lực. Sửa biên cuối là ngoại lệ owner đã duyệt. Hủy future giữ người/thời gian UTC và lý do, cùng transaction; user identity lấy từ SESSION_CONTEXT `UserId` mà NT24 đã xác thực, không nhận từ input nghiệp vụ. NT24 cần chốt UserId là định danh biểu diễn được trong NVARCHAR(128); không dùng giá trị test làm identity production.

## 5. Transaction, concurrency và lương hiện tại

Tất cả mutation: transaction độc lập, XACT_ABORT, TRY/CATCH, SERIALIZABLE, rollback toàn bộ. NV dùng đúng `FitLife:PT:{MaNV}`, Exclusive/Transaction/public/5000ms trước đọc kiểm tra; batch migration/sync khóa tăng dần. CN dùng `FitLife:A:Branch:{MaCN}` để tuần tự hóa các writer mức mới và hủy mức. Helper không GRANT riêng cho app. C phải tiếp tục áp dụng protocol chung, không coi app lock chỉ ở A là hết race tích hợp.

Batch lấy tập mã NV trong statement autocommit READ COMMITTED trước BEGIN TRAN, yêu cầu IMPLICIT_TRANSACTIONS OFF và không có transaction caller. Sau đó khóa app theo mã tăng dần rồi mới đọc/giữ khóa nghiệp vụ SERIALIZABLE. So sánh lại tập NV bằng EXCEPT hai chiều: khác tập thì rollback (52003 lương, 51301 CN), retry toàn batch; không lấy thêm app lock sau khi đã giữ khóa dữ liệu. Migration còn khóa riêng SalaryMigration trước các PT. Discovery không được dùng để quyết định tiền hoặc quyền: quyền được kiểm tra lại sau lấy khóa. Xem [protocol A–C](protocol-a-c.md). Procedure isolation được SQL Server khôi phục về caller khi kết thúc; test không dựa vào caller phải tự reset.

Lịch sử lương là **nguồn chính theo ngày**, LuongCoBan là bản lưu tương thích. Lên lịch không đổi lương hiện tại, sync chỉ đổi sau khi khoảng có hiệu lực. Đồng hồ không tự tạo transaction lúc nửa đêm: cần task 00:00 Asia/Ho_Chi_Minh, chạy bù/retry/log theo [vận hành lương](van-hanh-luong.md). Không tuyên bố cache luôn tức thời khi task chưa chạy hoặc lỗi. Hai API hồ sơ/lương dùng cùng biểu thức lấy khoảng hiệu lực; consumer dùng LuongHieuLuc và kiểm tra TrangThaiLuong, không lấy cache làm nguồn thay thế khi lịch sử bất thường.

Script sync import module log/retry riêng, giữ nguyên tham số caller, Windows Integrated Security và TLS certificate verification. Nó gọi interface `dbo.nt24_InitializeSalaryService` trước sync để adapter thật thiết lập danh tính service dựa trên principal được cấp; không có UserId/Role input và không cài initializer giả. Đây là **dependency đề xuất cần NT24 review**, chưa có implementation thật, script sẽ thất bại nếu thiếu initializer. Lỗi 52003 được retry toàn lần gọi; lương tối đa 3 attempt/2 delay 60 giây, CN giữ 4 attempt/3 delay. Không retry lỗi quyền, dữ liệu hoặc certificate; không hạ TLS để demo thành công.

Nghỉ việc và lên lịch lương cùng giữ khóa PT trước kiểm tra; thao tác commit sau phải kiểm tra lại và từ chối theo 52118/52119. Hủy là thao tác Admin riêng, có audit, không tự hủy do nghỉ việc. Lịch sử lương vẫn giữ lại, sync không phải tính payroll sau nghỉ. Mức hoa hồng đầu tiên cho CN mới vẫn là setup cần được kiểm soát, không tự chọn tiền/ngày mặc định khi thêm CN. Khi chưa có mức hiện tại, lên lịch sẽ fail thay vì dựng lịch sử giả. Đổi giờ CN cần C kiểm tra cùng transaction/protocol phù hợp; chưa nghiệm thu race cập nhật giờ–đặt lịch C thật.

<a id="salary-read-contract"></a>

### 5.1. Contract đọc lương sau R05

`a_TraCuuNhanVien` trả theo thứ tự: MaNV INT, HoTen NVARCHAR(100), SDT VARCHAR(20), ChucVu NVARCHAR(30), MaCNHienTai INT NULL, LuongHieuLuc BIGINT NULL, LuongLuuSan BIGINT, NgayNghiepVu DATE, DaDongBo BIT, TrangThaiLuong VARCHAR(8). `a_TraCuuLuongHienTai` trả 6 cột theo thứ tự: MaNV, LuongHieuLuc, LuongLuuSan, NgayNghiepVu, DaDongBo, TrangThaiLuong. Hai output có chung semantics; ngày là ngày tại SE Asia Standard Time trong lần đọc, không nhận ngày caller.

| Trạng thái | Lương hiệu lực | DaDongBo | Consumer |
|---|---|---|---|
| VALID, cache khớp | Một mức từ lịch sử hôm nay | 1 | Dùng LuongHieuLuc |
| VALID, cache trễ | Một mức từ lịch sử hôm nay | 0 | Dùng LuongHieuLuc; theo dõi/chạy lại sync |
| MISSING | NULL | 0 | Cảnh báo thiếu lịch sử; không dùng cache để che lỗi |
| OVERLAP | NULL | 0 | Cảnh báo chồng khoảng; cần xử lý dữ liệu qua quy trình kiểm soát |

Consumer đang đọc cột hồ sơ LuongCoBan phải đổi sang tên mới; đây là sửa contract NT35 chưa merge. Không thay contract procedure hoa hồng #51/#55. Hai API đọc riêng không tạo snapshot chung nếu caller đọc qua thời điểm đổi ngày hoặc có writer; kiểm thử đối chiếu cùng trạng thái dữ liệu/ngày. Min chỉ lấy mức khi count=1, không chọn ngầm một trong các khoảng chồng.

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
| 20 test ban đầu | 20 PASS, giữ nguyên expected/actual | 04_admin_a.test.sql chỉ đổi bảng nhận output hồ sơ, giữ assertion |
| Test mới NT35 | 33 PASS | Migration/rollback, reception, lịch lương, hủy/audit, overlap, quyền, hai session, timeout/release, cache và report cũ |
| Tổng NT35 | **53 PASS, 0 FAIL** | SQL Server 2022 Express 16.0.1000.6; DB `FitLife_A35_Test_75b6a90b`; `%TEMP%/fitlife-a35-history-current.json` |
| Regression #55 (gồm 29 baseline #51) | **69 PASS, 0 FAIL** | DB `FitLife_A55_Test_96309d04`, `%TEMP%/fitlife-a55-results.json`; không cộng 29 lần nữa |
| Regression #59 sau cài schema 07 | **21 PASS, 0 FAIL** | Hai Realistic + hai Large trên DB mới; `%TEMP%/fitlife-a35-seed-regression.json`; generator/validation cũ không đổi |
| Regression #43 | DDL/metadata/valid cases đạt; **25 ca từ chối đúng kỳ vọng** | DB `FitLife_A35_DDL_61e06bfc`; `%TEMP%/fitlife-a35-ddl-results.json`; test chỉ đổi USE sang DB riêng và mở rộng SQLCMD include |

Các hàng trên là bằng chứng baseline 3d18c3e; kết quả chạy lại sau sửa nằm tại mục 9. Không cộng các nhóm test thành tỷ lệ hoàn tất toàn hệ thống. Regression #59 không phải benchmark; không bật IO/TIME hoặc lấy thời gian sinh làm bằng chứng cải thiện. #47/#51 được đối chiếu semantics: CN theo NgayTap, mỗi MaLH một lần, trạng thái 2, bất thường/subtotal, ngày hai biên và D+1 giữ nguyên. Procedure report/transfer/schema gốc giữ nguyên; riêng batch sync CN thay thứ tự discovery/khóa.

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

Chưa đủ để đổi NT35 toàn tiêu chí sang PASS: provider/mapping/service initializer NT24 thật chưa có; facade giới hạn quyền cho transfer/report cũ chưa triển khai; chưa tích hợp C thật hoặc nghiệm thu scheduler/TLS/account; chưa bổ sung điều chuyển non-PT vì owner yêu cầu sử dụng procedure điều chuyển hiện tại. Non-PT, mức đầu CN mới, payroll sau nghỉ và số CN vượt bộ seed 12 cần owner xác nhận phạm vi demo. Quy tắc lịch lương so với ngày nghỉ đã chốt và được kiểm tra theo R06, không còn là câu hỏi mở.

Thay đổi là mở rộng schema được owner yêu cầu; #59 generator vẫn sinh bốn bảng gốc, conversion phải chạy sau seed và trước tiếp nhận. Dữ liệu test ngày tham chiếu quá khứ không được tự backfill salary quá khứ bằng mức hiện tại. Chỉ chuẩn bị PR `Refs #80`; không merge hoặc đóng issue, không triển khai production. Audit local có trước vẫn ngoài commit.

<a id="review-r01-r06"></a>

## 9. Kết quả sửa review R01–R06

Ngày thực thi 22/12/2026, SQL Server 2022 Express 16.0.1000.6. [Evidence JSON](../../../sql/tests/evidence/nt35-review-r01-r06.json) lưu từng Test/Expected/Actual/Result của cả ba suite, mã lỗi hai session, transaction và exit code entry; không chỉ lưu tổng PASS.

| Finding | Trạng thái | Thay đổi và bằng chứng |
|---|---|---|
| R01 — Entry point | FIX | Import module tách biệt, không đè param. Thực thi chính Invoke-ALuongSync.ps1 trong child pwsh: SQL thành công qua fixture, SQL lỗi, thiếu Database, TLS lỗi và kết nối từ chối đều kiểm tra args/log/exit |
| R02 — Vòng chờ batch/writer | FIX trong protocol A | Discovery autocommit giải phóng khóa nguồn; app lock tăng dần trước đọc nghiệp vụ; so lại tập sau khóa, không lấy thêm khóa muộn. 18 cặp chạy đồng thời + 2 ca tiếp nhận giữa discovery/khóa; kiểm tra dữ liệu và transaction; C thật vẫn chưa tích hợp |
| R03 — Retry 52003 | FIX | 52003 → thành công: 2 attempt, 1 delay 60, exit 0; liên tục: 3 attempt, 2 delay 60, exit 1. 52103/229: 1 attempt, không delay, exit 1. CN regression giữ 4 attempt |
| R04 — Verification migration | FIX | Hợp lệ giữ nguyên/marker=1; thiếu hiện tại, chồng, thiếu NV, gap tương lai, sai baseline và NULL tiền đều 52103, snapshot không đổi/tx=0; không sửa dữ liệu lỗi |
| R05 — Contract lương | FIX | Hai API khớp trên bốn trạng thái: synced, stale, MISSING, OVERLAP. Invalid trả NULL hiệu lực, cờ 0 và cảnh báo; không trả cache như lương hiện tại |
| R06 — Lương/nghỉ việc | FIX | Trước ngày nghỉ được phép, bằng/sau từ chối 52118; pending ngăn nghỉ 52119; hủy rõ ràng rồi nghỉ D+1 thành công. Hai thứ tự race đều giữ dữ liệu đúng |

### 9.1. Regression và phạm vi

| Suite | Expected | Actual | Result / evidence |
|---|---|---|---|
| NT35 cũ | 53 assertion giữ cùng Test/Expected/Actual/Result | 53 bản ghi khớp hoàn toàn evidence baseline; 0 FAIL | PASS, phần đầu NT35.Checks trong JSON |
| R01–R06 bổ sung | Toàn bộ assertion đạt | 67 PASS, 0 FAIL | PASS, phần còn lại NT35.Checks |
| Tổng runner NT35 | Complete=True, không FAIL | 120 PASS, 0 FAIL, DB FitLife_A35_Test_d70f713c | PASS; sql/tests/04_admin_a.test.ps1 |
| #55, gồm baseline #51 | 69 ca đạt; report/transfer/CN sync không đổi contract | 69 PASS, 0 FAIL, DB FitLife_A55_Test_9500ac94 | PASS; sql/tests/02_solutions_a.test.ps1 |
| #59 sau schema bổ sung | 21 ca đạt; số dòng/constraints/tái lập/guards | 21 PASS, 0 FAIL; 2 Realistic + 2 Large ở DB riêng | PASS; Regression59 trong JSON |
| #43 | Không đổi schema bốn bảng gốc | Git diff xác nhận file 01 không đổi; các suite trên tạo DDL và chạy thành công | Không chạy lại riêng 25 ca từ chối trong lượt sửa này; kết quả 25 ca tại mục 7 là lịch sử |

Realistic mỗi bản 12 CN / 700 NV / 1.000 LSCT / 24 mức; Large 12 / 70.000 / 100.000 / 24. Seed 20261222, ngày tham chiếu 2026-12-22; so sánh bản sao cùng seed theo cả hai chiều và kiểm tra khác seed. Generator/validation #59 không đổi. Không dùng thời gian chạy test làm benchmark #63.

### 9.2. Khóa, rollback và hai session

Trước sửa tại baseline review 3d18c3e, đã quan sát vòng chờ: batch giữ KEY S của NHAN_VIEN và đợi application lock PT101; writer giữ app lock và đợi KEY X của batch (sessions 67/69). Giao tác batch kết thúc bằng timeout 52003. Đây là vòng chờ đã tái hiện, không ghi nhận nó như một lỗi SQL 1205 nếu thực tế không có mã đó.

Sau sửa, 18 cặp được chạy: sync–writer 3 lần, migration–writer 3 lần, sync–migration 1, hai migration 1, hai writer cùng NV 1, khác NV 1, CN sync–writer 1, điều chuyển cũ–sync lương 1, salary trước nghỉ 3, nghỉ trước salary 3. Cả 18 cặp có open_transaction_count=0 khi kết thúc; không có 1205 hoặc app-lock timeout ngoài dự kiến. Sáu cặp R06 có bên sau từ chối đúng 52118/52119, trạng thái cuối đúng; 12 cặp R02 thành công cả hai bên. Hai writer khác NV: bên thứ hai hoàn tất khi bên đầu còn giữ app lock; không kết luận không có SQL blocking ở mọi workload.

Hai ca bổ sung giữ app lock PT101 để batch chờ sau discovery, tiếp nhận NV mới ở session khác rồi thả khóa: batch phát hiện tập đổi, trả 52003; retry toàn batch gồm NV mới và verification thành công. Đây là lỗi tập đổi có chủ ý, không tính thành timeout hoặc deadlock. Các assertion xác minh tên writer đã lưu, cache khớp lịch sử, điều chuyển có khoảng D+1, marker migration duy nhất và trạng thái cuối mỗi race R06.

Test timeout thực trong 53 ca cũ vẫn giữ: holder giữ PT để hết 5000ms, nhận 52003, snapshot bảng/audit/marker không đổi, tx=0, khóa lấy lại được sau rollback holder. Test R01/R03 tạo SQL 52003 có chủ ý để kiểm tra retry, không gọi đó là app-lock timeout tự nhiên. Những dữ liệu/constraint/trigger delay lỗi chỉ thuộc DB test, không cài vào DB dự án. Không kéo dài timeout để làm test qua.

### 9.3. Entry point và phần chưa thực thi

| Ca thực thi entry PowerShell | Expected | Actual | Kết quả |
|---|---|---|---|
| SQL 52003 lần đầu rồi thành công | 2 calls / 1 delay 60 / exit 0 | 2 / 1 / 0; giữ Server/Database/LogPath; status thành công có Changed/date | PASS |
| SQL 52003 liên tục | 3 calls / 2 delay 60 / exit 1 | 3 / 2 / 1; mã lỗi cả ba log 52003 | PASS |
| SQL dữ liệu 52103 | 1 call / 0 delay / exit 1 | 1 / 0 / 1 | PASS |
| SQL permission 229 | 1 call / 0 delay / exit 1 | 1 / 0 / 1 | PASS |
| Thiếu Database | Không gọi SQL/log, exit khác 0 | Không log, exit 1 | PASS |
| Đường SQL mặc định, certificate test chưa tin cậy | Từ chối an toàn, không hạ TLS | -2146893019, 1 attempt, exit 1; args giữ nguyên | PASS cho đường lỗi; không phải TLS tích hợp thành công |
| Đường SQL mặc định, tcp:127.0.0.1,1 không có listener | Thất bại có giới hạn, exit 1 | 10061, 1 attempt, exit 1; args giữ nguyên | PASS |

Các ca SQL qua SqlCall dùng kết nối DB test thật và lỗi SQL thật/THROW fixture; Delay là hook ghi nhận giá trị 60, không chờ thật. Hai ca SQL mặc định không inject SqlCall. Hai lần harness ban đầu thất bại do wrapper không truyền exit code và không dừng khi thiếu tham số đã được sửa; chỉ lần chạy đầy đủ sau sửa mới được dùng làm bằng chứng PASS.

Không skip ca nào trong 120/69/21. Các hạng mục ngoài ma trận chưa thực thi, không phải PASS: NT24 production/mapping/initializer, đăng nhập thành công bằng service identity và TLS tin cậy, C thật, task đã cài/boot/missed-run và chờ 60 giây thật. Adapter mock chỉ dùng trong DB test. PR tiếp tục **Draft — NOT READY FOR MERGE** đến khi owner review bản sửa và các dependency nghiệm thu còn mở; không đổi NT35/NT24/C hoặc #80 sang PASS dựa trên số test.
