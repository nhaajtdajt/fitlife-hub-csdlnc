# Module A — Giải pháp và script GĐ2 bước 2.3

## 1. Nền thiết kế và phạm vi

Nguồn: [đề bài](../../../de.md), [phân công/hợp đồng A–C](../../phan-cong.md), [quyết định nhóm](../../quyet-dinh.md), [quy trình A](../../gd1/a/quy-trinh.md), [quy trình C](../../gd1/c/quy-trinh.md), [logic GĐ1](../../gd1/thiet-ke-tong.md), [vật lý #43](thiet-ke-vat-ly.md), [kịch bản #47](kich-ban.md), [ma trận](ma-tran-tham-chieu.md) và [baseline #51](phan-tich-truy-van.md).

Branch `a/gd2-module-a-solutions` xuất phát từ `e6302d2`, chứa đầy đủ #43/#47/#51. Sau fetch, PR #86/#87/#88 vẫn OPEN. Không đổi cột, PK, AK, FK, CHECK, kiểu tiền BIGINT, ngày hai biên hoặc ba kịch bản. Script dùng SQL Server 2016 SP1+ cho CREATE OR ALTER và AT TIME ZONE; kiểm thử thực tế trên SQL Server 2022 Express.

| File | Vai trò / thứ tự |
|---|---|
| [02_procs_a.sql](../../../sql/02_procs_a.sql) | Báo cáo hoa hồng, sau DDL A và bảng lịch C |
| [03_write_procs_a.sql](../../../sql/03_write_procs_a.sql) | Điều chuyển PT và đồng bộ MaCNHienTai |
| [04_indexes_a.sql](../../../sql/04_indexes_a.sql) | Index ứng viên tùy chọn cho #63, chỉ bảng A |
| [05_permissions_a.sql](../../../sql/05_permissions_a.sql) | Role opt-in, không tự gán tài khoản |
| [02_solutions_a.test.ps1](../../../sql/tests/02_solutions_a.test.ps1) | Kiểm thử riêng, tạo CSDL mới và mock C; không dùng trên CSDL dự án |

Chạy từng script bằng sqlcmd `-f 65001 -b -d <CSDL_đích>` hoặc SSMS hiểu GO. Không DROP bảng cũ. Chạy lại procedure cập nhật định nghĩa, index/role kiểm tra tên trước tạo; không tự sửa một index cùng tên khác định nghĩa. Cần kiểm tra metadata nếu triển khai vào CSDL đã có thay đổi khác.

## 2. Đường truy cập và index

Baseline #43 đã có bốn clustered PK và hai nonclustered UNIQUE: LSCT(MaNV,NgayBatDau), HHCN(MaCN,NgayBatDau). Không tạo lại hai index cùng tiền tố này. Khóa clustered MaLSCT/MaHHCN đã có trong leaf của nonclustered index; NgayKetThuc, MaCN của LSCT và MucHoaHongMoiBuoi chưa được INCLUDE. Tra khoảng có thể dùng tiền tố NV/CN và ngày bắt đầu, sau đó kiểm tra điều kiện cuối/NULL bằng lookup hoặc đường truy cập khác; không mặc định mọi lần đều seek.

| Workload | Lựa chọn | Thứ tự/INCLUDE/filter | Trade-off và phương án khác |
|---|---|---|---|
| A1 tra LSCT, A2 kiểm tra giai đoạn | Tái sử dụng UNIQUE hiện có | MaNV bằng trước, NgayBatDau có miền ngày sau; giữ kiểm tra NgayKetThuc | INCLUDE thêm cuối/CN có thể giảm lookup nhưng trùng phần lớn index và tăng ghi; chưa tạo index bao phủ dư khi LSCT khoảng 1.000 dòng |
| A1 tra mức | Tái sử dụng UNIQUE HHCN | MaCN bằng trước, NgayBatDau sau | Mẫu khoảng 24 dòng có thể quét rẻ; chưa tạo bản sao INCLUDE tiền/ngày cuối chỉ vì có JOIN |
| A3 danh sách hiện tại | Index ứng viên IX_A_NHAN_VIEN_ChiNhanh | Key MaCNHienTai; INCLUDE HoTen,SDT,ChucVu; filter IS NOT NULL | MaNV clustered PK có sẵn trong leaf. Lọc CN khác NULL có thể dùng index, bao phủ output A3. Đổi CN/nhập/nghỉ việc và sửa các cột INCLUDE tăng ghi/log; lưu thêm bản sao tên/SĐT. Chỉ khoảng 700 NV nên có thể không đáng lợi; cần so có/không ở #63 |
| C: lịch tháng/trạng thái, lịch vướng NV | Chỉ đề xuất phối hợp C | Ứng viên NV,NgayTap INCLUDE MaCN,TrangThai,ThoiGianBatDau; hoặc NV,NgayTap lọc TrangThai=0 cho lịch vướng; đường tháng/trạng thái cho báo cáo rộng cần đánh giá riêng | Không tạo các index này. NV trước giúp lọc PT nhưng không tối ưu sẵn báo cáo toàn CN; filtered index trạng thái 0 không phục vụ lịch hoàn thành và tăng chi phí chuyển trạng thái |

Index mới là ứng viên kỹ thuật, chưa có kết quả hiệu năng. Bảng nhỏ có thể hợp lý khi quét; #63 phải đo cả ghi đồng bộ và thay đổi cột INCLUDE, không chỉ SELECT. Không partition LSCT/HHCN/NV: hiện nhỏ, cần tra nhiều giai đoạn theo NV/CN, chưa có vấn đề lưu trữ/xóa dữ liệu theo kỳ của A để bù độ phức tạp. Partition log C thuộc owner C, không làm ở đây.

## 3. Báo cáo hoa hồng

API: `dbo.a_TinhHoaHong @Nam, @Thang, @MaNV=NULL, @MaCN=NULL`. Kiểm tra kỳ và CN lọc tồn tại; quyền xem CN phải được lớp gọi giới hạn đúng người dùng, procedure không có mô hình danh tính để tự suy quyền CN. Role báo cáo/điều chuyển bên dưới dành cho nhân sự/kế toán toàn hệ thống, không cấp thẳng cho quản lý bị giới hạn CN.

Baseline #51 OUTER APPLY được giữ: đếm mọi giai đoạn NV tại NgayTap trước so CN; chỉ dùng mức khi đúng một giai đoạn và một khoảng mức. Không TOP 1/DISTINCT che lỗi, không JOIN làm mất buổi thiếu mức. Biểu thức tiền DECIMAL(38,0) tránh trần SUM(BIGINT), không đổi cột tiền. Có buổi bất thường thì ChuaDayDu=1; tiền chỉ là phần buổi hợp lệ. TamTinh riêng theo kỳ chưa kết thúc hoặc lịch trạng thái 0 đã tới giờ bắt đầu.

Giải pháp chọn SELECT INTO #PhanLoai trong transaction SERIALIZABLE cùng phép đếm lịch chờ. Sau commit chỉ đọc #PhanLoai và scalar đã chụp để trả ba result set: header, nhóm PT/CN, chi tiết buổi gồm bất thường. Ngay cả khi nguồn đổi sau commit, các output không đọc lại nguồn. Thời điểm báo cáo được chốt trong transaction, không dùng làm cam kết snapshot wall-clock tuyệt đối khi phải chờ khóa.

Thay thế: lặp CTE làm lại phân loại cho từng output; SNAPSHOT transaction có thể giảm chặn nhưng cần bật cấu hình/version store chung. SERIALIZABLE dùng được không cần ALTER DATABASE, đổi lại giữ khóa nguồn và có thể chặn writer/deadlock. Temporary table có ghi/đọc tempdb và chi phí cấp phát, không mặc định nhanh hơn; lưu kết quả một lần để bảo đảm tái sử dụng và dễ giữ output cùng dữ liệu. PK/đường ghi hiện có vẫn quyết định kế hoạch tra khoảng. #63 cần đo tổng report gồm tạo temp và đọc mọi output.

Không lưu bảng chốt kỳ. Nếu tất cả lỗi thì tiền NULL, ChuaDayDu=1; không có lịch thì SoBuoi=0, danh sách rỗng và tổng NULL. Cờ bất thường trên header là trạng thái chung của phạm vi lọc; consumer không được diễn giải nhóm riêng đủ dữ liệu thành báo cáo chung đầy đủ.

## 4. Điều chuyển, transaction và protocol A–C

API: `dbo.a_DieuChuyenPT @MaNV, @MaCNDich`. Không có tham số ngày hồi tố. Sau khi có khóa, lấy ngày Asia/Saigon D; hiệu lực D+1. Procedure kiểm tra PT/CN, đếm và lấy cùng một giai đoạn bao phủ D bằng điều kiện hai biên giống nhau. Giai đoạn đó bắt buộc mở (NgayKetThuc IS NULL); nếu đã hẹn kết thúc hôm nay hoặc tương lai thì trả lỗi nghiệp vụ 51205 trước UPDATE, không thay thế yêu cầu nghỉ/điều chuyển đã hẹn theo QT-A03/QT-A09 và #47. Tiếp tục kiểm tra không có giai đoạn tương lai; kiểm tra cả chồng khoảng lịch sử của PT; đích khác hiện tại; không lịch Đã đặt từ D+1 sai CN đích. Có lịch vướng thì trả danh sách rồi THROW 51208. Caller phải xử lý exception, không coi result set trước lỗi là thành công.

UPDATE cũ kết thúc D và INSERT mới từ D+1 trong một transaction SERIALIZABLE, XACT_ABORT + TRY/CATCH rollback toàn bộ. MaCNHienTai không đổi trong D, không sửa lương/chức vụ/lịch PT. Procedure từ chối transaction ngoài để không vô tình rollback giao tác không thuộc quyền của nó. Khi lỗi/deadlock/timeout, retry toàn yêu cầu với kiểm tra/ngày mới, không chạy riêng INSERT.

### Protocol bắt buộc phối hợp C

1. Bắt đầu transaction, lấy `sp_getapplock` Exclusive, resource **FitLife:PT:{MaNV}**, Exclusive, owner Transaction trong cùng CSDL, principal public tường minh, timeout 5000ms; nếu mã trả về âm thì rollback, không tiếp tục ghi.
2. A kiểm tra lịch sử và lịch vướng trước ghi; C sau khi lấy cùng khóa phải kiểm tra lại lịch sử công tác bao phủ NgayTap, chức vụ PT và mọi điều kiện gói/lịch của C trước INSERT/UPDATE. Không dựa vào MaCNHienTai khi job trễ.
3. Giữ khóa tới commit/rollback; các đường sửa công tác, nghỉ việc, đặt/đổi lịch và bảo trì lịch sử phải tuân cùng thứ tự trước đọc các bảng liên quan. Đồng bộ A cũng dùng resource này. Không dùng khóa theo session hoặc khác resource/principal.

Khóa theo MaNV thay khóa thô trước review. PT khác nhau không tranh cùng application lock; khóa vật lý/range và đồng bộ nhiều NV vẫn có thể gây chờ. Đồng bộ discovery danh sách mã và khóa lần lượt theo thứ tự tăng dần trước đọc lịch sử; không còn resource khóa thô. Timeout 5000ms là quyết định kỹ thuật, lỗi lấy khóa làm rollback toàn bộ. Phương án khóa toàn nhân sự đơn giản hơn nhưng tuần tự hóa PT không liên quan nên không dùng; khóa theo MaNV cần mọi writer phối hợp, không thay cho ràng buộc gói/unique C. Bàn giao đầy đủ, bao gồm đổi PT cần khóa mã cũ/mới theo thứ tự, tại [protocol-a-c.md](protocol-a-c.md). Chưa sửa code C và không tuyên bố tích hợp race A–C hoàn chỉnh.
### Trigger, procedure và quyền

Chọn procedure cho luồng có điều kiện, trả danh sách lỗi và ghi nguyên tử. Không thêm trigger lặp lại cùng phép kiểm tra: trigger khoảng chồng phải xử lý multirow/concurrency, không thay thế protocol khi C đặt lịch. Role opt-in `a_personnel_operator` chỉ EXEC báo cáo/điều chuyển; `a_sync_operator` chỉ EXEC đồng bộ, mỗi role đều DENY DML trực tiếp lên bốn bảng A; ownership chain cùng dbo cho phép procedure ghi. Không tự thêm user/member, không thu hồi quyền người khác. DML bằng admin/sysadmin hoặc role ngoài vẫn có thể phá quy tắc; không coi đây là cơ chế bảo vệ mọi truy cập đặc quyền. C cần quyền tối thiểu/đường ghi riêng do C quản lý. Các luồng nhập/mức hoa hồng về sau phải có API bảo vệ R09/bất biến trước khi mở quyền ghi, chưa tạo ngoài phạm vi yêu cầu hiện tại.

## 5. Đồng bộ MaCNHienTai và SQL Server Express

API: `dbo.a_DongBoChiNhanh`, không nhận ngày quá khứ. Lấy hôm nay sau khi giữ khóa, dùng #DeXuat để đếm giai đoạn cho toàn NV trong cùng transaction SERIALIZABLE. Bất kỳ NV có nhiều giai đoạn hôm nay thì THROW 51302, không UPDATE ai và không chọn MIN làm vị trí. Không giai đoạn thì đề xuất NULL; một thì CN tương ứng. UPDATE chỉ các giá trị khác, so NULL tường minh; output NgayDongBo,SoDongThayDoi. Chạy lại cùng ngày/dữ liệu cho 0 thay đổi, nhưng vẫn có chi phí đọc/kiểm tra và khóa.

Phương án vận hành chính là Windows Task Scheduler gọi `sql/ops/Invoke-AChiNhanhSync.ps1` bằng pwsh lúc 00:00 Asia/Ho_Chi_Minh (UTC+07:00) và khi khởi động máy. Script gọi procedure qua System.Data.SqlClient với Windows Integrated Security, kiểm tra TLS, ghi JSONL trạng thái/thời điểm/số dòng/lỗi và retry lỗi tạm thời tối đa 3 lần cách 60 giây. Cấu hình StartWhenAvailable để chạy bù và IgnoreNew tránh task trùng; chưa cài task trên máy owner. Xem [hướng dẫn vận hành](van-hanh-dong-bo.md) và template đi kèm. sqlcmd chỉ dùng cài các script SQL hoặc gọi thủ công khi quản trị, không phải luồng vận hành chính và không thay thế log/retry của PowerShell.

Thay thế: tính lại ở mọi SELECT tăng tra lịch sử và trái lựa chọn bản lưu #43; trigger trên ghi lịch sử không tự chạy lúc ngày chuyển D+1; Agent không phù hợp Express. Không dùng vòng WAITFOR thường trú trong CSDL.
Schema không có bảng log job; không tự thêm để lưu trạng thái. Giai đoạn triển khai phải chốt nơi giám sát ngoài CSDL, cảnh báo lỗi/trễ và retry tránh trùng task. Sau lỗi chồng khoảng phải sửa dữ liệu bằng đường quản trị kiểm soát, không retry vô hạn. Chạy bù sau nhiều ngày lấy ngày hiện tại, không ghi đè bản hiện tại bằng snapshot ngày cũ. #63 tính cả SELECT + temp + UPDATE + log/khóa/retry thực tế của phương án lưu sẵn.

Script vận hành và hướng dẫn đã được chuẩn bị tại [van-hanh-dong-bo.md](van-hanh-dong-bo.md): log thời gian/trạng thái/số dòng/lỗi, tối đa 3 retry ngoài lần đầu với khoảng chờ 60 giây chỉ cho lỗi tạm thời, chạy bù StartWhenAvailable + boot và khóa task IgnoreNew. Không cài task, không hardcode credential. Script yêu cầu Windows Integrated Security và certificate SQL Server đáng tin cậy; chưa nghiệm thu TLS/service account ở môi trường owner.

## 6. Kiểm thử và giới hạn tích hợp

Chạy từ root repo: `pwsh -File sql/tests/02_solutions_a.test.ps1`. Cần quyền tạo CSDL kiểm thử trên `.\SQLEXPRESS`; script tạo tên mới FitLife_A55_Test_<suffix>, không chạm CSDL dự án và giữ DB để đối chiếu. SQL được cài nguyên từ script repo, baseline trích từ #51. Dùng mock sáu cột hợp đồng C, không giả định đã có MaGHV hay ràng buộc chính thức C. Các fixture và CHECK chèn lỗi chỉ có ở DB test, không thay schema repo.

Lần thực thi cuối: SQL Server 2022 Express 16.0.1000.6, DB `FitLife_A55_Test_e37e8acf`: **69 PASS, 0 FAIL**, gồm 67 ca trước review bổ sung và 2 ca mới (ngày kết thúc D, D+7). Expected/actual đầy đủ tại [ket-qua-kiem-thu-55.md](ket-qua-kiem-thu-55.md); JSON cục bộ tại `%TEMP%/fitlife-a55-results.json`.

| Nhóm | Expected | Actual |
|---|---|---|
| Baseline29 | Đúng các ca thiếu/chồng khoảng, thời điểm bắt đầu, danh sách, rollback, sync của #51 | 29 PASS |
| Report SP | 5 buổi, 620.000 đồng | Đúng; header đầy đủ |
| Có/không index A3 | Các ô chi tiết report, tổng và danh sách A3 tương đương | Đúng; chưa đo tốc độ hoặc chứng minh A3 dùng index |
| Thiếu mức / chồng mức SP | 320.000 / 470.000 một phần, 5 dòng chi tiết, chưa đầy đủ | Đúng |
| Điều chuyển / chờ hiệu lực | Sang CN2, yêu cầu kế tiếp lỗi 51205 | Đúng |
| Một khoảng hiện tại đã hẹn kết thúc D hoặc D+7 | Lỗi 51205 trước ghi; lịch sử/NV/lịch hẹn không đổi, transaction đóng | Cả hai ca PASS |
| INSERT lỗi sau UPDATE | CHECK test gây lỗi 547, rollback còn đúng một khoảng gốc mở | Đúng |
| Sync / chạy lại | 2 rồi 0 dòng đổi | Đúng |
| Sync chồng khoảng | Lỗi 51302, không tự chọn CN | Đúng |
| Hai session | Mock writer C giữ app lock, A hết timeout lỗi 51201 | Đúng |
| C commit lịch cũ rồi A thử lại | A đọc lại và từ chối 51208 | Đúng |

Đã kiểm tra database user không login và ownership chain: EXEC procedure phù hợp thành công, 12 ca I/U/D trực tiếp trên bốn bảng bị lỗi 229, role nhân sự không EXEC sync; role sync gọi API thành công và không ghi trực tiếp. Đã kiểm tra app lock khác PT, release commit/rollback, report khi writer đang thay mức. Chưa kiểm tra đường ghi C thật, cả hai thứ tự race tích hợp hoặc tải nhiều phiên, tài khoản ứng dụng thật, crash giữa output và mạng hay hạ tầng scheduler. Test hiện tại chứng minh khóa dùng cùng resource và kiểm tra lại, không thay cho tích hợp A–C. Không chạy benchmark #63, không sinh dữ liệu lớn #59, không khẳng định tăng hiệu năng. Các output report dựa trên tập tạm cố định; chưa đo thời gian giữ khóa khi report lớn.

## 7. Đối chiếu workload và acceptance criteria #55

| Mục | Hiện trạng |
|---|---|
| KB-A1 | API báo cáo, temp tái sử dụng, hai cờ độc lập, phát hiện khoảng lỗi |
| KB-A2 | API transaction, kiểm tra lịch/overlap/pending, rollback; protocol chung C cần tích hợp |
| KB-A3 | Giữ hai SELECT #51, index ứng viên riêng, API đồng bộ idempotent và kế hoạch kích hoạt Express |
| Đề xuất giải pháp + script + giải thích | Các mục 2–5 và bốn script mới, không partition hoặc trigger dư |
| Kiểm thử | Script riêng, 69 ca thực thi, giới hạn mock/hai session nêu ở mục 6 |
| Mở PR | Tạo PR từ branch solutions, base #88 trong khi ba PR nền còn mở; không merge tự động |
| Review PR Module B | Không có PR B trong danh sách PR toàn trạng thái kiểm tra được; chưa thể review. Không coi tiêu chí này đã hoàn tất |

Owner cần review index ứng viên ở #63, tích hợp protocol từng PT phía C, gán role cho tài khoản thật và cấu hình Task Scheduler/TLS/log/cảnh báo trên môi trường vận hành. Cần owner C tích hợp cùng resource trước khi coi yêu cầu đồng thời xuyên module hoàn tất. Ba PR nền vẫn chờ merge; issue #55 chưa được đóng hay coi đạt toàn bộ các checkpoint PR/review.

Tham khảo SQL Server: [filtered index](https://learn.microsoft.com/en-us/sql/relational-databases/indexes/create-filtered-indexes), [Express và Windows Task Scheduler](https://learn.microsoft.com/en-us/troubleshoot/sql/admin/schedule-automate-backup-database), [isolation levels](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-transaction-isolation-level-transact-sql). Các nguồn giải thích khả năng nền tảng, không chứng minh hiệu năng FitLife Hub.
