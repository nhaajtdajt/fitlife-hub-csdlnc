# Tra quyền tại cổng · Kiểm chứng ngày 19/12/2026

**Đạt dưới 50 ms trong 120 đợt đã đo ở cấu hình cuối.** Mỗi đợt có 10.001 mã QR sẵn sàng cùng lúc, chia thành 5 lô 1.700 mã và 1 lô 1.501 mã qua 6 kết nối SQL đã mở. Đo từ mốc xuất phát chung trước khi chia lô, gồm chờ xử lý, mã hóa JSON, truyền qua driver tới SQL Server, truy vấn và kiểm tra chuỗi kết quả. Thời gian của mỗi mã là lúc cả lô trả xong. Không có 10.001 kết nối SQL đồng thời.

| Cấu hình | Số đợt đạt toàn bộ | Tổng mã ≥50 ms | Trung vị p95 từng đợt | Max |
|---|---:|---:|---:|---:|
| C_TraQuyenLoat, cùng 6 kết nối và RPC | 0/20 | 103.916 | 78,129 ms | 116,806 ms |
| C_TraCongNhanh, cùng mã và ngày cố định | 20/20 | 0 | 17,187 ms | 35,730 ms |
| C_TraCongNhanh, đồng hồ SQL thực | 100/100 | 0 | 15,143 ms | 37,768 ms |

[Đối chứng](img/large/fast.json) · [Đồng hồ thật](img/large/live_fast.json) · [Log](img/large/fast.txt) · [Hồi quy](img/large/regression_fast.txt)

Cả hai thủ tục được làm nóng trước bài đối chứng. Mỗi nhóm có một nửa số đợt chỉ dùng Gym/Yoga và một nửa xen kẽ vé, Spa, gói hết hạn và PT. Mỗi đợt hỗn hợp có đúng 2.000 mã phải bị từ chối. So sánh từng vị trí, bao gồm cả phản hồi từ chối, trong tổng cộng 1.200.120 lượt ở cấu hình cuối. Kiểm tra riêng toàn bộ 200.000 gói so với C_Quyen, mã trùng, mã không tồn tại, trừ lượt cuối, đổi hạn và rollback. Các kết quả trên dùng SQL Server 2022, bảng A/B mô phỏng và [bộ dữ liệu lớn](benchmark.md).

## Phương án

[07_gate_fast_c.sql](../../../sql/07_gate_fast_c.sql) tạo indexed view C_QuyenCong có khóa MaGHV. SQL Server duy trì điều kiện loại gói và số lượt trong cùng giao dịch cập nhật bảng nguồn. Từng lần đọc vẫn kiểm tra ngày kích hoạt và hết hạn bằng ngày Việt Nam. NOEXPAND đọc trực tiếp chỉ mục của view. Đổi lại, ghi gói và đổi danh mục phát sinh thêm chi phí. Đo ngày 27/12/2026 trên SQL Server 2022 Express với bốn module đã ghép, 800 lần `d_ThanhToan` mua một gói Gym cho mỗi trường hợp, xen kẽ có và không có chỉ mục của view: trung vị đều 8,3 ms, p95 đều 12,6 ms, không thấy chậm đi. SCHEMABINDING ràng buộc các cột nguồn, cần phối hợp B trước khi thay đổi DDL. Giữ các SET option đầu file cho mọi kết nối ghi, gồm cả D khi thanh toán.

Cài 07 sau 01–06 và bảng A/B. Gọi bằng tài khoản C_Operator. Ví dụ trong lab cố định ngày 15/12/2026:

```sql
EXEC dbo.C_TraCongNhanh @DanhSach=N'[1,120001,132001,1,999999]';
-- 10110
```

Mảng gồm mã gói số nguyên, mỗi vị trí nhận 1 nếu được phép và 0 nếu bị từ chối. Giới hạn 8.000 mã/lệnh do STRING_AGG varchar, dùng tối đa 1.700 như bài thử. Truy vấn chỉ trả quyền. Dùng C_TraQuyen để biết lý do. C_Vao vẫn xác thực lại và ghi log trong giao dịch để xử lý tranh lượt. Không mở cổng chỉ dựa trên kết quả đọc.

## Chạy lại

Sau khi tạo lab theo [README](README.md), chạy từ thư mục sql/tests/c trong môi trường Python đã cài pymssql. LAB là tên lab riêng. Không bật Python -O.

```sh
python fast.py "$LAB"
python live_fast.py "$LAB"
```

[fast.py](../../../sql/tests/c/fast.py) dùng đồng hồ cố định của lab. [live_fast.py](../../../sql/tests/c/live_fast.py) dùng đồng hồ thật rồi khôi phục giờ lab, chỉ phù hợp ngày 13–19/12/2026 vì đây là hạn vé mẫu. Ngoài khoảng này dùng bài cố định. Hai script ghi lại JSON và thoát lỗi nếu bất kỳ mã nào ở đường mới đạt từ 50 ms. [burst.py](../../../sql/tests/c/burst.py) thực hiện chia lô và đo. Giữ nguyên các phép đo cũ để đối chiếu.

Giới hạn của kết quả là workload đọc theo lô đã có sẵn, client và DB trên cùng máy, kết nối đã mở. Chưa tính thời gian đợi gom mã ở cổng, mạng liên chi nhánh, ghi log, tải ghi nền hay API. Bản thử trước khi dùng RPC từng có đợt 101,575 ms ([log](img/large/fast_v2.txt)). Bản cuối tái sử dụng luồng, gửi JSON gọn qua callproc và giới hạn độ dài chuỗi kết quả. Số đo hữu hạn không bảo đảm độ trễ tối đa trên mọi môi trường.
