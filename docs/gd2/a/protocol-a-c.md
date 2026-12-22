# Bàn giao A–C: protocol khóa PT

Áp dụng cho mọi đường đặt, đổi, hủy hoặc hoàn thành lịch PT của C và đường thay đổi công tác của A. Chưa sửa code C; owner C cần tích hợp và kiểm thử với schema thật trước khi coi bảo vệ xuyên module hoàn tất.

## Resource chung

| Thuộc tính | Giá trị bắt buộc |
|---|---|
| Database | Cùng CSDL FitLife đã cài bảng A/C, không lấy khóa tại master hoặc CSDL test khác |
| Principal | `public`, khai báo tường minh `@DbPrincipal='public'` |
| Resource | `FitLife:PT:` + MaNV dạng INT đổi sang NVARCHAR(11), không có zero padding, ví dụ `FitLife:PT:101` |
| Mode / Owner | `Exclusive` / `Transaction` |
| Timeout | 5000ms |
| Kết thúc | Giữ tới COMMIT/ROLLBACK; không release sớm trước ghi |

```sql
-- Skeleton bàn giao, không phải procedure C được cài đặt.
BEGIN TRANSACTION;
DECLARE @rc INT, @Resource NVARCHAR(255);
SET @Resource=CONCAT(N'FitLife:PT:',CONVERT(NVARCHAR(11),@MaNV));
EXEC @rc=sys.sp_getapplock @Resource=@Resource,
 @LockMode='Exclusive', @LockOwner='Transaction',
 @LockTimeout=5000, @DbPrincipal='public';
IF @rc<0
BEGIN
 ROLLBACK TRANSACTION;
 THROW 51400,N'Không lấy được khóa PT; yêu cầu chưa được ghi.',1;
END;
-- Chỉ từ đây mới đọc dữ liệu để kiểm tra điều kiện và ghi.
-- Caller dùng TRY/CATCH + XACT_ABORT; mọi lỗi phải rollback.
-- COMMIT sau khi tất cả kiểm tra và thay đổi thành công.
```

Mã rc >= 0 là lấy khóa thành công; mã âm gồm timeout/cancel/deadlock/lỗi tham số. Không tiếp tục ghi khi rc âm. A trả 51201 (điều chuyển), 51301 (đồng bộ), rollback toàn giao tác. Không coi khóa theo Session là tương đương khóa Transaction.

## Thứ tự và kiểm tra lại

1. Xác định MaNV từ tham số bất biến. Khi đổi PT, phải khóa cả mã cũ và mới theo thứ tự số tăng dần; nếu phải đọc mã cũ để tìm đối tượng khóa, đó chỉ là discovery, sau khi giữ khóa phải đọc lại và xác nhận lịch không đổi PT. Nếu tập PT đã đổi, rollback và bắt đầu lại.
2. Lấy khóa trước đọc kiểm tra nghiệp vụ; nhiều PT phải lấy theo cùng thứ tự tăng dần. A đồng bộ liệt kê mã NV để discovery, khóa tất cả theo thứ tự đó rồi mới đọc khoảng công tác/đề xuất giá trị. Không sửa trực tiếp lịch sử ngoài protocol.
3. C kiểm tra lại chức vụ PT và **LICH_SU_CONG_TAC tại NgayTap**, gồm cả giai đoạn chờ hiệu lực, sau khi có khóa. Không lấy MaCNHienTai làm sự thật cho ngày tập. Kiểm tra lại gói, buổi còn, giờ hoạt động, lịch trùng theo quy trình C và ghi trong cùng giao tác.
4. A kiểm tra lịch trạng thái 0 từ D+1 trước đóng/mở công tác. Sau khi A commit, C phải từ chối lịch mới ở CN cũ không còn hợp lệ. Sau khi C commit lịch vướng, A phải từ chối điều chuyển. App lock không thay UNIQUE chống trùng lịch của C hoặc ràng buộc giờ/gói.
5. Lỗi hoặc timeout: rollback toàn bộ. Nếu retry thì kiểm tra lại mọi điều kiện và ngày nghiệp vụ, không retry một INSERT tách rời. Không giữ khóa trong lúc chờ thao tác người dùng hoặc truy cập dịch vụ ngoài.

Hai PT khác mã không xung đột **application lock**. Vẫn có thể chờ nhau qua khóa bảng/range dưới SERIALIZABLE hoặc lúc sync cần khóa nhiều NV; không hứa toàn hệ thống không có blocking/deadlock. So với khóa thô cũ, đổi sang theo MaNV giảm phạm vi tuần tự hóa ứng dụng, chưa chứng minh tăng throughput. Đồng bộ toàn NV có thể giữ nhiều khóa; #63 cần đo cả thời gian giữ khóa và chi phí phối hợp.

Role của C không được tự cấp DML vào LSCT/HHCN. A không thay index, permission hay procedure C. DML bởi sysadmin/db_owner hoặc đường khác không tuân protocol vẫn có thể phá tính đúng; cần inventory các writer khi ghép module. Các API tiếp nhận/nghỉ việc/đổi mức hoa hồng chưa được triển khai ở #55; chưa mở đường ghi cho chúng qua role mới và không tuyên bố bảo vệ đủ toàn bộ nghiệp vụ.

Kiểm thử mock đã có hai session, timeout cùng PT, mã khác độc lập ở application lock, release khi commit/rollback và A kiểm tra lại lịch C đã commit. C thật vẫn cần áp dụng protocol và kiểm thử cả hai thứ tự race với gói/unique/trigger thực tế.

Nguồn ngữ nghĩa: [Microsoft Learn — sp_getapplock](https://learn.microsoft.com/en-us/sql/relational-databases/system-stored-procedures/sp-getapplock-transact-sql).
