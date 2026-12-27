# Thiết kế vật lý và kết quả thực nghiệm C

[Chạy lại](README.md) · [Kịch bản và ma trận](kich-ban.md) · [DDL](../../../sql/01_tables_c.sql) · [Index](../../../sql/02_indexes_c.sql)

## 1. Từ mô hình logic đến SQL Server

Mọi cột đều NOT NULL trừ cột ghi rõ NULL. Ba PK tự tăng bigint IDENTITY. MaGHV, MaCN, MaNV là FK int tạm theo bộ thử, lần lượt tham chiếu GOI_HOI_VIEN, CHI_NHANH và NHAN_VIEN của nhóm.

| Bảng | Cột và kiểu | Tổ chức lưu trữ |
|---|---|---|
| CHECK_IN | MaCI bigint, MaGHV int, MaCN int, ThoiGianVao datetime2(3), ThoiGianRa datetime2(3) NULL, ThietBiVao nvarchar(100), ThietBiRa nvarchar(100) NULL | PK nonclustered toàn bảng trên PRIMARY giữ duy nhất MaCI. Clustered unique (ThoiGianVao, MaCI) phân vùng tháng |
| LICH_HEN_PT | MaLH bigint, MaGHV int, MaNV int, MaCN int, NgayTap date, ThoiGianBatDau time(0), TrangThai tinyint mặc định 0 | PK clustered. UX_C_PT giữ duy nhất bộ PT, ngày, giờ khi TrangThai khác 1 |
| DANH_GIA_HLV | MaDG bigint, MaLH bigint FK tới lịch, Diem tinyint, NhanXet nvarchar(1000) NULL | PK clustered, UNIQUE MaLH giới hạn một đánh giá cho mỗi lịch |

Giờ lưu theo Việt Nam, C_Now cộng 7 giờ vào UTC. Cổng hoạt động trong giờ mở cửa theo giả định GĐ1. Không dùng giới hạn sức chứa để chặn khách. Độ chính xác thời gian phiên là mili giây.

## 2. Bảo đảm nghiệp vụ

| Ràng buộc | Cơ chế và lý do |
|---|---|
| R06 | CHECK trên thứ tự vào/ra, miền trạng thái 0/1/2, điểm 1–5. FK chặn mã không có thật |
| R14 | C_Quyen kiểm tra loại và hạn. C_Vao giữ UPDLOCK trên gói trước khi kiểm tra, trừ lượt nếu hữu hạn và thêm log trong một giao dịch XACT_ABORT. Quét ngoài giờ mở cửa bị từ chối (51022) để job cuối ngày luôn đóng được phiên. Mã lỗi 51000–51002 |
| R15–R16 | C_Khung sinh giờ tròn 0–22, kiểm tra trọn 60 phút trong giờ hoạt động. UX_C_PT loại lịch đã hủy. Lỗi unique 2601/2627 khi đặt được trả thành 51016 |
| R17–R19 | C_Dat khóa nhân viên rồi hội viên, kiểm tra lịch xuyên các gói và công tác tính cả hai biên. Chọn gói PT đủ hạn có số buổi lớn hơn số lịch giữ. Ưu tiên hạn sớm, rồi mã nhỏ. Cần A/B phối hợp như [hướng dẫn](README.md) |
| R20–R21 | C_Huy chỉ đổi 0 thành 1 nếu đúng chủ và đúng hạn. C_HoanThanh khóa gói, đổi 0 thành 2 và trừ buổi trong giao dịch nhỏ. Lịch lỗi bị bỏ qua và báo ở SoLichLoi, không chặn lịch sau. Không sửa lịch tháng trước. Tác vụ báo số lịch cũ chưa hoàn tất để đối soát thay vì thay đổi hoa hồng kỳ đã khóa |
| R22 | C_DanhGia lọc chủ lịch và trạng thái 2 trước INSERT. UNIQUE trên MaLH chặn cả hai yêu cầu chấm đồng thời |

R14, R15, R17–R22 có phần được thực thi qua thủ tục và phân quyền. C_Operator và C_Job bị cấm DML trực tiếp trên ba bảng. Quản trị viên và script nạp lịch sử có thể bỏ qua kiểm tra trong thủ tục. Không cấp tài khoản quản trị cho nghiệp vụ.

## 3. Chỉ mục và phân vùng

- IX_C_Mo chỉ chứa phiên có ThoiGianRa NULL. Khóa MaGHV, thời điểm vào và MaCI giúp tìm phiên mới nhất của từng gói. Đóng phiên làm mất một mục index. B cần hỗ trợ tìm danh sách gói theo MaHV.
- UX_C_PT hỗ trợ kiểm tra chỗ và chặn tranh lịch. IX_C_Goi tra trùng theo gói và đếm số lịch giữ. IX_C_DenGio chỉ chứa trạng thái 0, sắp theo ngày, giờ, mã. Đặt, hủy và hoàn thành phát sinh thêm ghi chỉ mục.
- pf_C_Thang dùng RANGE RIGHT lúc 00:00 ngày đầu tháng, các phân vùng cùng filegroup PRIMARY. Biên dưới thuộc tháng mới. PK toàn bảng và IX_C_Mo không phân vùng nên phải xét lại nếu dùng SWITCH lưu trữ. Truy vấn theo tháng dùng đúng datetime2(3). Với báo cáo lấp đầy tại T, D chỉ được loại các phiên vào sau T. Đặt cận dưới đầu tháng có thể bỏ phiên còn mở từ trước T.
- Truy vấn thử tháng dùng CAST cùng kiểu cột và OPTION(RECOMPILE) cho cả hai phương án. Phân vùng không thay thế điều kiện lọc. Chi phí chia biên có dữ liệu và chi phí ghi index chưa được đo riêng.

## 4. Đo trước và sau trên bộ nhỏ

Xem [benchmark mở rộng](benchmark.md) để đối chiếu với 2 triệu phiên, chỉ mục báo cáo 06, kiểm thử giao dịch và thử ghép D.

SQL Server Developer 16.0.4335.5 chạy qua Docker amd64 trên Mac arm64. Dữ liệu mô phỏng A/B và dữ liệu C tổng hợp gồm 70.100 phiên, 70.001 lịch (70.000 hoàn thành, một đến hạn), 70.000 đánh giá. Các tháng 10, 11, 12 lần lượt có 26.000, 30.000, 14.100 phiên. Chỉ 100 phiên mở. Không suy rộng tỷ lệ này cho tải giờ cao điểm.

[Chương trình đo](../../../sql/tests/c/bench.py) dùng bản sao riêng. Trước tối ưu giữ PK, FK và clustered index thời gian, tạm gỡ UX_C_PT **chỉ trên DB thử**. Sau tối ưu khôi phục UX_C_PT, chạy 02 hai lần để kiểm tra khả năng chạy lại. Hai lượt cập nhật thống kê FULLSCAN, cùng dữ liệu và tham số, chạy làm nóng rồi đo 5 lần với STATISTICS IO, TIME, XML. So sánh kết quả trả về, lấy trung vị theo từng cột từ actual plan. CPU và elapsed tính bằng ms, số 0 do độ phân giải phép đo.

| Truy vấn và ảnh plan | Logical reads trước → sau | CPU trước → sau | Elapsed trước → sau |
|---|---:|---:|---:|
| [Tra quyền một gói](img/gate.png) | 4 → 4 | 0 → 0 | 0 → 0 |
| [Phiên mở một gói](img/open.png) | 536 → 2 | 3 → 0 | 3 → 0 |
| [Giờ bận một PT](img/slot.png) | 315 → 2 | 2 → 0 | 2 → 0 |
| [Lịch theo gói và ngày](img/member.png) | 315 → 2 | 2 → 0 | 2 → 0 |
| [Lịch đến hạn đầu tiên](img/due.png) | 315 → 3 | 3 → 0 | 3 → 0 |
| [Phiên vào tháng 11 tại CN 1](img/month.png) | 233 → 230 | 1 → 1 | 1 → 1 |

![So sánh execution plan tìm phiên mở](img/open.png)

Tìm phiên mở chuyển từ quét clustered index sang tìm trên IX_C_Mo, giảm khoảng 99,6% lượt đọc. Tra quyền vẫn dùng hai khóa của B. [Plan tháng 11](img/after-month.sqlplan) chỉ truy cập một phân vùng nhưng thời gian trung vị không giảm vì bản cơ sở đã có khóa theo thời gian. Kết quả ủng hộ chỉ mục lọc và khả năng loại phân vùng, chưa chứng minh lợi ích tốc độ đáng kể của partition.

[Số liệu 5 lần đo](img/metrics.json) · [Log kiểm thử](img/run.txt) · [12 actual plan và 6 ảnh](img/). PNG dựng từ cây toán tử XML bằng [render.py](../../../sql/tests/c/render.py). Đây là phép đo từng câu truy vấn, chưa phải thời gian toàn bộ giao dịch.

## 5. Tải và tranh chấp

- 16 kết nối đã mở, mỗi kết nối gọi C_TraQuyen 40 lần với mã Gym hợp lệ khác nhau. 640/640 thành công, 0% lỗi. Có tối đa 16 yêu cầu chồng thời gian ở phía client. Độ trễ từ gửi SQL đến nhận dòng đầu có p50 2,57 ms, p95 3,84 ms, lớn nhất 9,04 ms. Không mẫu nào đạt hoặc vượt 50 ms. Chỉ đo đường SQL qua driver, chưa đo toàn API hay chứng minh hơn 10.000 yêu cầu đồng thời trên máy chủ.
- [Kiểm thử](../../../sql/tests/c/check.py) dùng hai phiên độc lập cùng chờ một tín hiệu. Hai INSERT trực tiếp cùng khung đều thành công khi thiếu UX_C_PT. Có index, một bên lỗi 2601. Qua C_Dat, bên thua nhận 51016. Cùng hội viên khác gói bị 51013, tranh buổi cuối bị 51014, tranh vé cuối chỉ ghi một phiên.
- Đã thử khóa nhân viên với giao dịch điều chuyển mô phỏng, hủy sát biên 2 giờ, ép lỗi FK sau trừ vé, lỗi số dư khi hoàn thành, chạy bù và chạy lại, quyền ghi, chủ đánh giá, lịch sử, hiệu suất và phiên qua biên tháng. Phiên qua nửa đêm là dữ liệu đặc biệt để thử điều kiện báo cáo. Đã kiểm tra D3 thật ở lượt mở rộng, đã kiểm tra thêm thủ tục điều chuyển A trong bộ thử nhóm.
