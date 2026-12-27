# GĐ2 Module B — Giải pháp và lý do chọn

Bước 2.3, issue #56. Số đo lấy từ [do-hieu-nang.md](do-hieu-nang.md).

| Script | Nội dung |
|---|---|
| [02_procs_b.sql](../../../sql/02_procs_b.sql) | 12 thủ tục và vai trò `fitlife_b` |
| [03_indexes_b.sql](../../../sql/03_indexes_b.sql) | 1 chỉ mục |
| [04_module_b.test.sql](../../../sql/tests/04_module_b.test.sql) | 44 ca kiểm thử, chạy cùng `d_ThanhToan` thật của D |

## 1. Vấn đề 4: lưu sẵn và cộng dồn

| Phương án | Đọc mỗi lần | Khi 8 quầy cùng thanh toán | Kết luận |
|---|---|---|---|
| Cộng lại hóa đơn trong năm | ~7.400 trang | 174/200 hóa đơn hỏng vì deadlock | Bỏ |
| Cộng lại, thêm chỉ mục `HOA_DON(MaHV, NgayLap)` | 27 trang | Chạy tốt | Dùng được, nhưng thêm chỉ mục ~17 MB phải ghi ở mọi hóa đơn |
| **Lưu sẵn, cộng dồn** | **3 trang** | **Chạy tốt** | **Chọn** |

Thêm chỉ mục cũng giải quyết độ chậm: thời gian thanh toán đo được ngang với cộng dồn (9,9 so với 9,5 ms). Nhóm vẫn chọn cộng dồn vì chi phí không tăng theo số hóa đơn, không cần chỉ mục trên bảng ghi nhiều nhất, và cột `Hang` lưu sẵn còn phục vụ KB-B2, KB-B3. Cái giá là dữ liệu dư thừa có thể lệch, được kiểm soát bằng: cập nhật trong cùng giao dịch với hóa đơn, `CHECK` hạng theo chi tiêu, chặn ghi thẳng, và job tính lại.

**Vì sao dùng thủ tục, không dùng trigger trên `HOA_DON`:** lúc hóa đơn được thêm thì chi tiết chưa có nên trigger chưa biết phải tạo gói nào. Thủ tục chạy đúng thời điểm, và người đọc `d_ThanhToan` thấy rõ bước này.

## 2. Job đầu năm

`b_ResetHangDauNam` tính lại `TongChiTieu` từ hóa đơn của năm hiện tại thay vì đặt về 0, nên chạy trễ hoặc chạy lại vẫn đúng. Điểm không đổi.

- **Chia lô 2.000 hội viên:** SQL Server thường khóa cả bảng khi một câu lệnh giữ khoảng 5.000 khóa; lô nhỏ để quầy vẫn thanh toán được.
- **Khóa hội viên trước, đọc hóa đơn sau:** thanh toán của D cũng khóa hội viên trước khi ghi hóa đơn, nên không hóa đơn nào bị sót hay cộng hai lần. Đã chạy job chồng lên 200 thanh toán: 0 hội viên lệch.

SQL Server Express không có SQL Server Agent, nên đặt lịch bằng Windows Task Scheduler trên máy chủ (chưa cài trên máy nào):

```powershell
schtasks /Create /TN "FitLife B reset hang" /SC MONTHLY /M JAN /D 1 /ST 00:00 /TR "sqlcmd -S .\SQLEXPRESS -E -d FitLife -I -b -Q \"EXEC dbo.b_ResetHangDauNam\""
```

## 3. Chỉ mục

**Tạo:** `IX_B_GOI_HOI_VIEN_HoiVien (MaHV, NgayHetHan) INCLUDE (MaHM, NgayKichHoat, SoBuoiConLai)`. Tra cứu gói từ 979 xuống 12 trang. Phục vụ cả đặt lịch PT của C.

Phần `INCLUDE` chỉ bớt thêm 3 trang, thời gian không nhanh hơn rõ. Giữ vì mỗi gói trả về bớt được một lần quay lại bảng chính; đổi lại mỗi lần C trừ buổi (~2.930 lần/ngày) phải sửa thêm chỉ mục. Nếu C đo thấy trừ buổi chậm thì bỏ `SoBuoiConLai` khỏi `INCLUDE`.

**Đã thử và không tạo:**

| Chỉ mục | Kết quả đo | Vì sao không |
|---|---|---|
| `HOI_VIEN(Hang)` | 1.848 → 300 trang, 22,3 → 21,6 ms | Dùng 1 lần/tuần, còn mỗi lần đổi hạng phải ghi thêm |
| `HOA_DON(MaHV, NgayLap)` | Lịch sử điểm 35,4 → 1,4 ms | Chỉ ~50 lần/ngày, tiết kiệm chừng 1,7 giây/ngày; mọi hóa đơn phải ghi thêm. Bảng của D nên D quyết định nếu màn hình hóa đơn cũng lọc theo hội viên |
| Chỉ mục riêng cho `SDT`, `CCCD` | | `UNIQUE` đã tạo sẵn |

## 4. Phân vùng: không dùng cho bảng của B

`GOI_HOI_VIEN` tăng ~252.000 dòng/năm, chưa tới 20 MB cả chỉ mục, và được đọc theo `MaGHV` hoặc `MaHV` chứ không theo khoảng ngày. Phân vùng theo ngày sẽ bắt mỗi lần tìm phải dò nhiều phân vùng. Phân vùng thuộc về `CHECK_IN` (C) và `HOA_DON` (D).

## 5. Lưu ý cho người dùng thủ tục

- **D:** gọi `sp_CapNhatDiemHang` đúng một lần cho mỗi hóa đơn, trong giao dịch. Thủ tục không tự biết hóa đơn đã được cộng hay chưa; việc chống gửi trùng nằm ở `MaYeuCau` của D.
- **C:** `b_LauChuaQuayLai` cần chỉ mục `CHECK_IN(MaGHV, ThoiGianVao)`. Dữ liệu mẫu để số buổi nguyên vẹn; khi sinh lịch PT và check-in thì C trừ `SoBuoiConLai` tương ứng.
- **Web:** gọi thủ tục với tham số đúng kiểu, `SDT` là `VARCHAR`. `Hang`, `GioiTinh` đã được cắt dấu cách trong `b_TraCuuHoiVien`.
- **Mã lỗi:** 51400–51410. Trùng do hai người đăng ký cùng lúc trả lỗi 2627; sai quy tắc loại gói trả lỗi 547.

| Mã | Ý nghĩa | Mã | Ý nghĩa |
|---|---|---|---|
| 51400 | Gọi ngoài giao dịch thanh toán | 51406 | Số điện thoại thuộc hồ sơ khác |
| 51401 | Hóa đơn không tồn tại | 51407 | Hội viên không tồn tại |
| 51402 | Job phải chạy ngoài giao dịch | 51408 | Phải tìm theo đúng một khóa |
| 51403 | Thông tin hội viên sai | 51409 | Tên hoặc loại gói không hợp lệ |
| 51404 | Nhân viên không có chi nhánh | 51410 | Không tìm thấy gói |
| 51405 | CCCD đã có hồ sơ | | |
