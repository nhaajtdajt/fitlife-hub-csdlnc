# Vận hành đồng bộ lương hiện tại

Entry: [Invoke-ALuongSync.ps1](../../../sql/ops/Invoke-ALuongSync.ps1); SQL: [a_DongBoLuongHienTai](../../../sql/10_history_admin_procs_a.sql). Script import [module dùng chung](../../../sql/ops/AChiNhanhSync.Functions.psm1), không dot-source entry đồng bộ CN. Server, Database và LogPath là tham số bắt buộc; import không thực thi SQL và không ghi đè tham số caller.

## Điều kiện triển khai

- Cài schema/procedure NT35 và chạy conversion hợp lệ trước khi bật đồng bộ. Lịch sử lương là nguồn chính; LuongCoBan là cache tương thích.
- NT24 phải cung cấp `dbo.nt24_InitializeSalaryService`, ánh xạ danh tính service từ database principal đáng tin và kiểm tra `Salary.Sync` trong `nt24_AuthorizeA`. Không nhận UserId/Role/MaCN tùy ý từ tham số người gọi. Repository chưa cung cấp initializer/mapping production; mock trong test không đáp ứng điều kiện này.
- Dùng Windows service identity có login/database user, role opt-in `a_salary_service` và quyền tối thiểu; không dùng sysadmin/db_owner hoặc hardcode credentials. EXEC được kiểm tra qua ownership chaining, role không có quyền DML trực tiếp lịch sử/cache.
- Provision certificate SQL Server đáng tin và ACL đọc script/ghi thư mục log; script giữ Encrypt=True, TrustServerCertificate=False và Windows Integrated Security. Chạy kiểm tra dưới chính account task trước khi bật lịch. Không bỏ TLS để làm test thành công.

```powershell
pwsh -NoProfile -NonInteractive -File sql/ops/Invoke-ALuongSync.ps1 `
 -Server "<instance>" -Database "<database>" -LogPath "<existing-log-directory>\a-salary-sync.jsonl"
```

Không truyền SqlCall/Delay trong cấu hình task vận hành; đây là hook script cho kiểm thử có kiểm soát, không phải cơ chế cung cấp danh tính từ Web.

## Lịch chạy, retry và log

Owner cấu hình Windows Task Scheduler hằng ngày lúc **00:00 Asia/Ho_Chi_Minh** (Windows SE Asia Standard Time, UTC+07:00), StartWhenAvailable và boot trigger chạy bù, IgnoreNew khi task cũ còn chạy. Theo [hướng dẫn Task Scheduler chung](van-hanh-dong-bo.md), thay action bằng entry lương, dùng log riêng; không bật thêm một tầng retry của Task Scheduler. Không cài task tự động trong PR này.

Lương có **tối đa 3 attempt tổng cộng**, tối đa 2 delay, mỗi delay 60 giây. CN vẫn giữ 4 attempt như #55. Module phân loại retry các mã 1205, -2, 51301, 52003, 53, 64, 233, 10053, 10054, 10060; 52003 có thể là app-lock timeout hoặc tập NV thay đổi sau discovery. Mỗi attempt gọi lại initializer và toàn procedure trên kết nối mới, không retry một câu ghi giữa transaction. Lỗi dữ liệu 52103/52106, permission 229/52001, thiếu adapter/initializer và certificate không thuộc danh sách retry. Hết số lần thử hoặc lỗi không retry: exit 1; thành công: exit 0.

Log JSONL gồm RunId, Server, Database, StartedUtc của run; mỗi attempt có số thứ tự, FinishedUtc, giờ +07:00, BusinessDate, Changed, Status, ErrorNumber/Error và Retry. Bắt buộc ghi được Started trước SQL. Nếu SQL đã commit nhưng ghi log lỗi, script thất bại; chạy lại an toàn vì procedure chỉ cập nhật giá trị thay đổi. Không log credentials. Giám sát cần kiểm tra có Succeeded cho ngày nghiệp vụ, không suy từ Changed=0; retention/cảnh báo do vận hành cấu hình.

Procedure tự lấy hôm nay theo SE Asia Standard Time, không nhận ngày quá khứ từ caller. Chạy bù lấy mức **hôm nay**, không replay cache ngày cũ. Thiếu/chồng khoảng thì rollback cả batch, cần xử lý dữ liệu có kiểm soát. Scheduler chưa chạy hoặc bị lỗi có thể làm cache trễ: consumer dùng LuongHieuLuc/TrangThaiLuong từ API, không coi LuongLuuSan là lương hiệu lực. Contract tại [quản trị NT35](quan-tri-nt35.md#salary-read-contract).

## Bằng chứng và giới hạn kiểm thử

[06_salary_ops_entry_a.ps1](../../../sql/tests/06_salary_ops_entry_a.ps1) chạy chính entry bằng child pwsh, giữ nguyên Server/Database/LogPath. Các ca SQL thử 52003 rồi thành công, hết retry, lỗi dữ liệu và permission chạy trên SQL Server riêng qua SqlCall fixture; Delay ghi nhận 60 thay vì chờ thật. Exit code được truyền từ entry qua wrapper child, không lấy exit 0 mặc định của wrapper.

Đường SQL mặc định không inject SqlCall đã được chạy: certificate chưa tin cậy bị từ chối, exit 1, mã -2146893019, 1 attempt; kết nối tcp:127.0.0.1,1 bị từ chối, exit 1, mã 10061, 1 attempt. Đây là kiểm thử thất bại an toàn và bảo toàn tham số, **không phải** chứng minh kết nối service/TLS production thành công. Thiếu Database không mở SQL, không tạo log và exit khác 0. Chưa thử task thật, missed-run/boot, thời gian chờ 60 giây thật hoặc initializer/service account production. Kết quả đầy đủ ở [bảng review R01–R06](quan-tri-nt35.md#review-r01-r06).
