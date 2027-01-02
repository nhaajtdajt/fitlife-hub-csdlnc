# Vận hành đồng bộ MaCNHienTai trên SQL Server Express

Script: [Invoke-AChiNhanhSync.ps1](../../../sql/ops/Invoke-AChiNhanhSync.ps1). Template tham khảo: [AChiNhanhSync.task.template.xml](../../../sql/ops/AChiNhanhSync.task.template.xml). Chưa import hay cài scheduled task trên máy owner.

Function dùng chung nằm tại [AChiNhanhSync.Functions.psm1](../../../sql/ops/AChiNhanhSync.Functions.psm1). Entry CN/lương import module, không dot-source entry có param block để tránh ghi đè Server/Database/LogPath. Đồng bộ lương có [hướng dẫn riêng](van-hanh-luong.md); default CN giữ 4 attempt, lương dùng 3 attempt tổng cộng theo quyết định owner.

## Cấu hình do owner thực hiện sau review

1. Cài các procedure A và script role. Tạo/chọn Windows service account, login/database user có kết nối đến đúng database, gán **a_sync_operator** bằng quy trình quản trị. Script không lưu username/password, không gán tài khoản nhóm; kết nối dùng Windows Integrated Security. Role nhân sự không được EXEC sync. Không cấp sysadmin/db_owner cho tài khoản task.
2. Cấp ACL ghi thư mục log cho service account, đọc script và không cho người dùng thường sửa script. Provision certificate SQL Server đáng tin cậy; script mặc định Encrypt=True, TrustServerCertificate=False. Kiểm tra kết nối/EXEC dưới chính account task trước khi bật lịch. Không hạ kiểm tra certificate để che lỗi cấu hình.
3. Trong Task Scheduler UI tạo/import bản đã thay placeholder, chọn executable pwsh thực tế và đường dẫn tuyệt đối. Chọn Run whether user is logged on or not, quyền tối thiểu. Thông tin đăng nhập task được cấu hình qua UI/OS, không hardcode vào XML, PowerShell hoặc Git. Không dùng S4U nếu cần truy cập SQL qua mạng bằng account này.
4. Trigger **00:00 Asia/Ho_Chi_Minh (UTC+07:00, Windows: SE Asia Standard Time)** hằng ngày. Template chứa boundary có offset +07:00; đổi thành mốc nửa đêm tương lai khi cấu hình và kiểm tra Next Run Time theo timezone máy. Nếu máy dùng timezone khác, kiểm tra UTC tương ứng là 17:00 ngày trước, không mặc định 00:00 giờ máy là đúng.
5. Bật StartWhenAvailable để chạy bù khi bỏ lỡ; boot trigger chạy sau khởi động. MultipleInstancesPolicy=IgnoreNew tránh chạy task trùng; không bật một tầng retry khác ở task vì script đã kiểm soát retry. Dù bị gọi tay trùng, procedure khóa theo NV và chỉ ghi giá trị khác, nhưng vẫn có thể timeout, cần log.

Ví dụ chạy tay sau khi cấu hình (không chứa credentials):

```powershell
pwsh -NoProfile -NonInteractive -File sql/ops/Invoke-AChiNhanhSync.ps1 `
 -Server "<instance>" -Database "<database>" -LogPath "<existing-log-directory>\a-sync.jsonl"
```

## Log, retry và chạy bù

Mỗi run có RunId và dòng Started trước ghi CSDL; mỗi attempt có StartedUtc, FinishedUtc, giờ +07:00, business date do procedure trả, status, Changed, error number/message và cờ Retry. Không log connection string hay credential. Nếu log không ghi được thì run thất bại; nếu SQL đã commit rồi mới lỗi log, lần chạy lại vẫn an toàn nhờ procedure idempotent. Exit code 1 cho thất bại, 0 cho thành công. Không dùng số dòng thay đổi 0 để suy job đã từng chạy: phải có status thành công và business date trong log.

Lỗi tạm thời 1205/deadlock, -2/timeout, 51301/không lấy khóa hoặc tập NV đổi, 52003/lỗi khóa lương hoặc tập NV đổi, lỗi kết nối được liệt kê trong module: **CN tối đa 3 lần retry ngoài lần đầu (4 attempt), cách nhau 60 giây**. 52003 phục vụ entry lương dùng chung engine, không đổi mã lỗi procedure CN. Lỗi dữ liệu 51302, thiếu quyền, xác thực, certificate, sai procedure không tự retry. Retry gọi lại toàn procedure với transaction mới, không tách một UPDATE để thử lại. Sau hết retry phải báo lỗi bằng exit code/log để giám sát cảnh báo; không có vòng lặp vô hạn. Kiểm thử retry dùng lỗi tiêm có kiểm soát và clock delay thay thế; chưa kiểm thử 180 giây chờ thật hoặc task trên máy owner.

Nếu bỏ lỡ lịch, lần chạy bù tính vị trí **hôm nay** theo CSDL, không replay snapshot ngày cũ vào MaCNHienTai. Job chạy lại cùng ngày/dữ liệu trả Changed=0. Nếu lỗi chồng khoảng thì cần xử lý dữ liệu bằng đường quản trị kiểm soát, không retry mù. Giám sát ngoài CSDL cần phát hiện không có Succeeded cho ngày hiện tại sau khoảng cho phép do owner chốt, kể cả máy/task không khởi động nên chưa có dòng Started. Chọn nơi gửi cảnh báo và log rotation/retention trong bước vận hành, chưa tự gửi email hoặc cài dịch vụ.

## Giới hạn kiểm thử

Test quyền dùng database users không login, kiểm tra ownership chaining trên DB test. Test log thành công gọi SQL thật qua connection của harness; retry/lỗi là mô phỏng, không chứng minh service account, TLS certificate, Task Scheduler, boot/missed-run đã cấu hình đúng. Các hạng mục này cần nghiệm thu trên môi trường owner. Không thay schema để thêm bảng log, không dùng SQL Server Agent.

Nguồn: [StartWhenAvailable](https://learn.microsoft.com/en-us/windows/win32/taskschd/tasksettings-startwhenavailable), [MultipleInstancesPolicy](https://learn.microsoft.com/en-us/windows/win32/taskschd/taskschedulerschema-multipleinstancespolicy-settingstype-element).
