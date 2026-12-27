# Kiểm chứng tải SQL Server · Module C

**Kết quả trước khi cài script 07.** Xem [kiểm chứng tra quyền mới](nfr.md) cho cấu hình đã tối ưu. Tất cả lượt đo trả kết quả đúng, nhưng một số vượt ngưỡng. Thời gian phía client bao gồm driver và truyền dữ liệu. Chưa đo API. Đề đặt mục tiêu dưới 50 ms cho tra quyền, không quy định p95. Vì vậy cần xem cả số lượt ≥50 ms.

## Dữ liệu và thiết bị

SQL Server Developer 16.0.4335.5, 8 CPU logic, khoảng 3 GiB bộ nhớ SQL nhận diện trong Docker amd64 trên Mac arm64. Đồng hồ nghiệp vụ cố định 19:00 ngày 15/12/2026. [Script sinh](../../../sql/tests/c/large.sql) dùng A/B mô phỏng có 120.000 hội viên, 200.000 gói, 12 chi nhánh và 520 PT. Đã kiểm tra FK, công tác, hạn gói, trùng lịch hội viên và số dư PT.

- 2.000.000 phiên trong 80 ngày, 25.000/ngày, 40% vào khung cao điểm, 10.000 phiên mở. Tháng 9–12 lần lượt có 100.000, 775.000, 750.000 và 375.000 phiên. Hai triệu là quy mô thử thêm. Đề yêu cầu ít nhất 70.000 dòng mỗi bảng minh họa.
- 260.000 lịch gồm 235.293 hoàn thành, 17.334 hủy, 7.373 đã đặt. Có 100.000 đánh giá. Phân phối được tạo theo công thức, không dùng để dự báo hành vi khách hàng.

## Đối chứng trên cùng dữ liệu

[Script](../../../sql/tests/c/large.py) tạm gỡ UX_C_PT trong giao dịch riêng rồi rollback. Đo lần lượt trước tối ưu, sau script 02 và sau khi thêm IX_C_CN_Ra ở script 06. Bước giữa chỉ đo hai truy vấn báo cáo. Mỗi câu làm nóng một lần rồi lấy trung vị 5 lần từ actual plan. Các kết quả truy vấn khớp giữa các phương án. Đơn vị mỗi ô lần lượt là logical reads / CPU ms / elapsed ms. Giá trị 0 ms do độ phân giải.

| Truy vấn và ảnh | Ban đầu | Sau 02 | Sau 02 + 06 |
|---|---:|---:|---:|
| [Tra quyền](img/large/gate.png) | 5 / 0 / 0 | — | 5 / 0 / 0 |
| [Phiên mở](img/large/open.png) | 15625 / 145 / 21 | — | 2 / 0 / 0 |
| [Khung PT](img/large/slot.png) | 1167 / 11 / 11 | — | 3 / 0 / 0 |
| [Lịch gói](img/large/member.png) | 1167 / 11 / 11 | — | 3 / 0 / 0 |
| [Đến giờ](img/large/due.png) | 1167 / 11 / 11 | — | 2 / 0 / 0 |
| [Phiên vào tháng 11](img/large/month.png) | 6029 / 63 / 9 | 5983 / 87 / 13 | 284 / 10 / 10 |
| [Hiện diện lúc 19h](img/large/present.png) | 15625 / 204 / 28 | 15296 / 149 / 55 | 35 / 0 / 0 |

Cả hai plan sau phân vùng đều chỉ đọc partition 4 cho tháng 11. Phân vùng riêng giảm ít lượt đọc và không cải thiện elapsed trong lần đo này. Chỉ mục bổ sung theo MaCN, ThoiGianRa giảm mạnh số trang phải đọc khi đếm phiên hiện diện. Đổi lại mỗi lần vào/ra phải cập nhật thêm chỉ mục. Chưa tách riêng chi phí ghi của chỉ mục này. [Số liệu và 16 plan](img/large/metrics.json).

## Tải từng giao dịch

[stress.py](../../../sql/tests/c/stress.py) dùng kết nối đã mở, mỗi client chờ xong mới gửi lượt tiếp theo. Đỉnh client là số lệnh chồng thời gian phía Python. Đỉnh SQL lấy mẫu sys.dm_exec_requests cách nhau ít nhất 10 ms, gồm lệnh đang chờ và có thể bỏ lỡ đỉnh ngắn. p95 và cực đại tính theo ms. Gói thường là Gym/Yoga, vé là Spa/vé lượt. Hai loại vào cổng đều chạy C_Vao đến COMMIT, đối chiếu số dòng và lượt vé trước khi dọn riêng dữ liệu đo.

| Loại | Client / đỉnh SQL | Lượt | p95 | Max | ≥50 ms | Lỗi |
|---|---:|---:|---:|---:|---:|---:|
| Tra quyền | 16 / 2 | 1024 | 4.081 | 10.458 | 0 | 0 |
| Vào thường | 16 / 16 | 1024 | 16.295 | 76.789 | 16 | 0 |
| Vào trừ vé | 16 / 16 | 1024 | 41.351 | 314.225 | 34 | 0 |
| Tra quyền | 32 / 4 | 1024 | 39.94 | 58.029 | 14 | 0 |
| Vào thường | 32 / 32 | 1024 | 55.675 | 141.886 | 70 | 0 |
| Vào trừ vé | 32 / 31 | 1024 | 27.877 | 46.767 | 0 | 0 |
| Tra quyền | 64 / 3 | 1024 | 22.184 | 42.032 | 0 | 0 |
| Vào thường | 64 / 63 | 1024 | 64.142 | 96.492 | 111 | 0 |
| Vào trừ vé | 64 / 64 | 1024 | 37.659 | 60.925 | 3 | 0 |
| Tra quyền | 128 / 5 | 2048 | 26.568 | 46.964 | 0 | 0 |
| Vào thường | 128 / 128 | 2048 | 74.961 | 98.367 | 928 | 0 |
| Vào trừ vé | 128 / 128 | 2048 | 127.982 | 166.417 | 1123 | 0 |
| Tra quyền | 256 / 11 | 4096 | 54.935 | 114.157 | 334 | 0 |
| Vào thường | 256 / 256 | 4096 | 351.73 | 545.509 | 3514 | 0 |
| Vào trừ vé | 256 / 256 | 4096 | 303.494 | 466.498 | 3424 | 0 |

**Chạy liên tục** với 32 kết nối trong 60.012 giây ghi thành công 195374 phiên Gym/Yoga, trung bình 3255.6 lượt/giây. p95 17.937 ms, p99 33.605 ms, cực đại 276.171 ms. Có 893 lượt từ 50 ms, 0 lỗi. Mẫu một phút chưa đại diện ba giờ cao điểm. Các đợt ngắn dao động mạnh. [Chi tiết từng mức và mỗi khoảng 10 giây](img/large/load.json).

## Đợt 10.001 yêu cầu cùng đến

[burst.py](../../../sql/tests/c/burst.py) đặt 10.001 mã sẵn sàng cùng thời điểm rồi dùng tối đa 16 kết nối. Đo từ lúc bắt đầu chung đến khi client kiểm tra xong kết quả từng lô, gồm thời gian chờ. Không có 10.001 truy vấn SQL chạy đồng thời. Đây là phép thử chỉ đọc. C_TraQuyenLoat dùng cùng C_Quyen, có thể trả chi tiết hoặc một chuỗi 1/0 theo thứ tự mã. Chế độ gọn không cung cấp lý do từ chối. C_Vao vẫn phải kiểm tra lại trong giao dịch. Không suy ra độ trễ của các yêu cầu đến rải rác phải đợi gom lô.

| Phản hồi | Mã/lệnh | Lệnh SQL | p95 của 3 đợt (ms) |
|---|---:|---:|---|
| Chi tiết | 1 | 10001 | 2221.206 / 3334.801 / 1777.485 |
| Chi tiết | 128 | 79 | 108.072 / 253.46 / 189.525 |
| Chi tiết | 512 | 20 | 221.089 / 172.442 / 173.769 |
| Chi tiết | 1024 | 10 | 123.717 / 140.797 / 104.835 |
| Gọn | 128 | 79 | 87.548 / 60.621 / 95.458 |
| Gọn | 512 | 20 | 53.486 / 49.732 / 44.988 |
| Gọn | 1024 | 10 | 48.841 / 49.154 / 50.428 |
| Gọn | 2048 | 5 | 44.264 / 60.894 / 64.588 |

[So sánh ban đầu](img/large/burst.json) dùng mã hợp lệ. [Kiểm tra lặp](img/large/repeat.json) dùng lô gọn 1.024 mã. Đợt hỗn hợp có 60% Gym/Yoga, 20% vé và 20% PT hoặc hết hạn bị từ chối đúng quy tắc. Mọi chuỗi đều được kiểm tra từng vị trí.

| Dữ liệu | Đợt hoàn toàn dưới 50 ms | Tổng mã ≥50 ms | Max (ms) |
|---|---:|---:|---:|
| Gym/Yoga | 6/10 | 16930 | 93.403 |
| Hỗn hợp | 6/10 | 15667 | 90.561 |

## Ghép với D

[Kiểm thử](../../../sql/tests/c/check_cd.py) dùng SQLCMD tạo 13 bảng từ C, D tại [PR #85](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/pull/85) và A/B mô phỏng. d_LapDay đếm đúng phiên qua tháng, loại phiên ra đúng T và cho phép tỷ lệ 101%. Trên bộ lớn, D và C_HienDien cùng trả 833 phiên tại CN1 lúc 19h. Sức chứa giả lập 100 và phân phối dồn giờ khiến tỷ lệ 833%, không phải số thực tế. [Log chạy](img/large/integration.txt).

Khi ghép, dùng 06_reporting_c.sql thay cho IX_C_Demo trong demo D. Không chạy d_setup.sql và d_seed.sql của demo D lên CSDL chung vì log demo thiếu MaGHV và ThietBiVao. D gọi sp_CapNhatDiemHang chỉ với MaHD, khác chữ ký bốn tham số trong phân công. B và D cần thống nhất trước khi xác nhận D1/B1. Cũng cần thống nhất giờ Việt Nam vì D dùng SYSDATETIME và C dùng UTC+7.
