# Module A — Ma trận tham chiếu và quy mô giao tác

## 1. Phạm vi và nguồn số liệu

Bước 2.2 — [Issue #51](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/51), theo [phân công](../../phan-cong.md). Các truy vấn tương ứng nằm trong [phân tích truy vấn](phan-tich-truy-van.md). Nghiệp vụ và tần suất kế thừa [ba kịch bản #47](kich-ban.md), [quy trình GĐ1 A](../../gd1/a/quy-trinh.md), [tần suất A](../../gd1/a/bang-tan-suat.md) và [quyết định nhóm](../../quyet-dinh.md). Thuộc tính/khóa theo [thiết kế logic](../../gd1/thiet-ke-tong.md), [thiết kế vật lý #43](thiet-ke-vat-ly.md) và [DDL](../../../sql/01_tables_a.sql).

[Đề bài](../../../de.md), vấn đề 5 yêu cầu xác định đúng chi nhánh PT tại ngày dạy để tính hoa hồng; không ấn định tần suất ba kịch bản A. Slide Chapter 09 – Physical Design không có trong các tệp repo hiện tại; tài liệu không sử dụng số liệu hoặc mẫu trích từ slide này.

Hợp đồng A–C trong `docs/phan-cong.md`: A chỉ đọc `LICH_HEN_PT(MaLH, MaNV, MaCN, NgayTap, ThoiGianBatDau, TrangThai)`. A cung cấp mã nhân viên, chức vụ, chi nhánh và lịch sử công tác để C kiểm tra vị trí PT. MaLH là khóa một lịch; không giả định kiểu vật lý của MaLH khi DDL C chưa được ghép. Không đọc thông tin gói/hội viên để tính lại nghiệp vụ của B/C.

### 1.1. Ký hiệu và đơn vị

- R = đọc bằng SELECT; W-I = ghi INSERT; W-U = ghi UPDATE; R/W = đọc và ghi; `—` = không truy cập trực tiếp. Không kịch bản nào DELETE dữ liệu.
- Ma trận mô tả tham chiếu logic trong câu lệnh, không tính lại các lượt kiểm tra FK hay duy trì PK/UNIQUE do SQL Server thực hiện nội bộ.
- Tần suất là **lượt nghiệp vụ**, không phải số round trip hay số câu SQL. Các dòng thành phần của cùng kịch bản không tạo thêm lượt nghiệp vụ.
- Số bản ghi liên quan là số bộ ứng viên, khớp, kết quả hoặc bị thay đổi được ghi rõ. Không đồng nhất với số bộ thực tế đã quét, số trang logical reads, thời gian hoặc số khóa; các đại lượng thực thi phụ thuộc kế hoạch, dữ liệu và cơ chế đồng thời.

### 1.2. Tần suất giữ nguyên #47

| Kịch bản | Tần suất toàn hệ thống | Nguồn / phạm vi |
|---|---|---|
| KB-A1 | Khoảng 24 lượt/tháng = 0,8 lượt/ngày theo tháng quy đổi 30 ngày | 2 lượt/tháng/chi nhánh × 12; gồm các lượt lọc PT/CN, không cộng thêm định mức riêng |
| KB-A2 | Dự trù tối đa khoảng 10 lượt/tháng ≈ 0,33 lượt/ngày cho PT | Là phần của khoảng 10 lượt điều chuyển mọi chức vụ/tháng, không khẳng định có 10 PT chuyển; không phải giới hạn nghiệp vụ |
| KB-A3 | Khoảng 120 lượt/ngày | Giả định 12 CN × 10; nằm trong 200 lượt tra cứu nhân viên/ngày A-F04, không cộng thêm vào A-F04 |
| Duy trì MaCNHienTai (QT-A05) | 1 lượt job/ngày, riêng với KB-A3 | A-F08; số lần chạy lại chưa có giả định, phân tích riêng tại mục 4 |

Tần suất thấp của KB-A1/KB-A2 không có nghĩa chi phí mỗi lượt thấp. Issue #51 có ví dụ 1 lượt xem/tháng/CN, trong khi #47 và A-F11 dùng 2 lượt; ở đây giữ tần suất #47 theo yêu cầu, không thay bằng ví dụ trong issue.

### 1.3. Quy mô và biến ước lượng

| Ký hiệu | Quy mô / ý nghĩa | Căn cứ và giới hạn |
|---|---|---|
| N, P, B | Khoảng 700 NV, 520 PT, 12 CN | Bộ giả định GĐ1; 12 CN là yêu cầu đề, N/P là giả định |
| L, H | Khoảng 1.000 dòng LSCT, 24 dòng mức hoa hồng | Khối lượng dự kiến GĐ1, không phải giới hạn bảng và không bắt buộc mỗi CN chỉ có 2 khoảng |
| C | Khoảng 260.000 dòng LICH_HEN_PT cho mẫu 3 tháng | Khối lượng dữ liệu dự kiến GĐ1, không phải dữ liệu đã sinh |
| T, M | Khoảng 87.000 lịch/tháng, trong đó khoảng 81.000 Đã hoàn thành | 2.900 × 30 và 2.700 × 30. Với bộ lọc, dùng T_f ≤ T và M_f ≤ M trong giả định tháng này; không phải số dòng quét chắc chắn |
| L_n | Số giai đoạn của NV cần xét | Trung bình L/N ≈ 1,43 dòng/NV ở mẫu chung; không dùng trung bình làm cận trên. Ví dụ PT 101 có 2 dòng sau điều chuyển |
| F_n, K_n | Số lịch Đã đặt của NV từ D+1; số lịch trong đó sai CN đích | 0 ≤ K_n ≤ F_n. Chưa có chân trời đặt lịch hay phân bố tương lai nên không đặt số trung bình; ví dụ thành công 0/0, ví dụ bị từ chối 1/1 |
| A_b | NV hiện tại tại một CN | Từ 0 đến N; nếu phân bố đều và toàn bộ N đang làm thì N/B ≈ 58. Không coi đây là số cố định của từng CN |
| U | NV có MaCNHienTai cần đổi khi đồng bộ | 0 ≤ U ≤ N. Chưa có tỷ lệ thay đổi/ngày; không suy từ tần suất điều chuyển tháng ra một số ghi chắc chắn |

Nếu tạm phân bố đều, M/B ≈ 6.750 buổi/CN/tháng và M/P ≈ 156 buổi/PT/tháng. Đây chỉ là tỷ lệ minh họa độ chọn lọc, không áp cho PT điều chuyển hoặc CN có tải lệch. Lịch sử và dữ liệu lịch có thể tiếp tục tăng; không dùng mẫu 3 tháng làm giới hạn lưu giữ.

## 2. Ma trận tham chiếu

### Ma trận tổng hợp I/R/U/D

Hàng là quan hệ; mỗi kịch bản/phương án có bốn cột I = INSERT, R = SELECT, U = UPDATE, D = DELETE. X đánh dấu tham chiếu trực tiếp. Cấu trúc này theo mẫu owner yêu cầu cho Chapter 09; không trích nội dung slide chưa có trong repo. Hai phương án A3 là thay thế, job nằm riêng với lượt xem. R trong bước UPDATE biểu thị đọc điều kiện/dữ liệu hiện có của quan hệ, không phải một SELECT độc lập.

| Quan hệ | A1 I | A1 R | A1 U | A1 D | A2 I | A2 R | A2 U | A2 D | A3 lưu I | A3 lưu R | A3 lưu U | A3 lưu D | A3 lịch sử I | A3 lịch sử R | A3 lịch sử U | A3 lịch sử D | Job I | Job R | Job U | Job D |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CHI_NHANH | — | X | — | — | — | X | — | — | — | X | — | — | — | X | — | — | — | — | — | — |
| NHAN_VIEN | — | X | — | — | — | X | — | — | — | X | — | — | — | X | — | — | — | X | X | — |
| LICH_SU_CONG_TAC | — | X | — | — | X | X | X | — | — | — | — | — | — | X | — | — | — | X | — | — |
| HOA_HONG_CHI_NHANH | — | X | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| LICH_HEN_PT (C) | — | X | — | — | — | X | — | — | — | — | — | — | — | — | — | — | — | — | — | — |

### 2.1. Mức kịch bản

| Kịch bản / phương án | CHI_NHANH | NHAN_VIEN | LICH_SU_CONG_TAC | HOA_HONG_CHI_NHANH | LICH_HEN_PT (C) | Tần suất |
|---|---|---|---|---|---|---|
| KB-A1 — báo cáo hoa hồng | R | R | R | R | R | 24/tháng |
| KB-A2 — điều chuyển PT | R | R | R/W (SELECT, UPDATE, INSERT) | — | R | Dự trù ≤ khoảng 10/tháng |
| KB-A3 — lọc MaCNHienTai | R | R | — | — | — | 120/ngày nếu chọn phương án này |
| KB-A3 — tra lịch sử hôm nay | R | R | R | — | — | Cùng 120/ngày nếu chọn phương án này, không cộng hai phương án |
| QT-A05 — duy trì thuộc tính (ngoài lượt xem) | — | R/W (SELECT, UPDATE) | R | — | — | 1 job/ngày, riêng |

### 2.2. Mức thao tác và số bộ liên quan mỗi lượt

Các mã Q là các mẫu trong `phan-tich-truy-van.md`. Tần suất thành phần tính trên những lượt đã đi tới bước đó; nhánh bị từ chối không thực hiện các thao tác ghi tiếp theo.

| Mã / thao tác | CHI_NHANH | NHAN_VIEN | LICH_SU_CONG_TAC | HOA_HONG_CHI_NHANH | LICH_HEN_PT | Tần suất thành phần | Số bộ liên quan / thay đổi |
|---|---|---|---|---|---|---|---|
| Q-A1.1 — phân loại từng buổi hoàn thành | R | R | R | R | R | 1 lần mỗi lượt báo cáo, 24/tháng | M_f buổi; 0/1 NV và CN khớp PK/buổi; đếm 0/1/n khoảng LSCT và mức/buổi. Trên dữ liệu đúng: 1 LSCT và 1 mức/buổi, kết quả vẫn M_f dòng |
| Q-A1.2 — tổng hợp kết quả Q-A1.1 | — | — | — | — | — | 1 lần mỗi lượt báo cáo | Đọc M_f dòng trung gian, tạo G nhóm PT/CN, G ≤ M_f; kèm trạng thái toàn phạm vi trên các dòng nhóm. Không truy cập bảng gốc mới nếu tái sử dụng kết quả |
| Q-A1.3 — kiểm tra lịch Đã đặt đã qua giờ | — | — | — | — | R | 1 lần mỗi lượt báo cáo | Z_f lịch khớp, 0 ≤ Z_f ≤ T_f; có thể trả một số đếm, không đồng nghĩa chỉ đọc 1 dòng |
| Q-A2.1 — hồ sơ và CN đích | R | R | — | — | — | Tối đa 1 lần/lượt điều chuyển | 0/1 NV và 0/1 CN đích; nếu hiển thị CN cũ thì đọc thêm tối đa 1 CN |
| Q-A2.2 — giai đoạn hôm nay / chờ hiệu lực | — | — | R | — | — | Tối đa 1 lần/lượt sau kiểm tra hồ sơ | Tối đa L_n dòng có thể liên quan; luồng đúng có 1 giai đoạn bao phủ D, không có giai đoạn chờ. Trả tất cả khớp để phát hiện 0 hoặc >1 |
| Q-A2.3 — danh sách lịch vướng | — | — | — | — | R | Tối đa 1 lần/lượt sau kiểm tra lịch sử | Xét F_n lịch tương lai, trả K_n lịch sai CN đích. Không có số trung bình đã chốt |
| Q-A2.4 — đóng giai đoạn cũ | — | — | R/W (UPDATE) | — | — | 1 lần/lượt được chấp nhận | Điều kiện chọn 1 dòng, cập nhật đúng 1 dòng; 0 dòng là xung đột/thay đổi trạng thái, phải hủy transaction |
| Q-A2.5 — mở giai đoạn mới | — | — | W-I | — | — | 1 lần/lượt được chấp nhận | Thêm đúng 1 dòng; không ghi MaCNHienTai trong D |
| Q-A3.0 — xác định CN | R | — | — | — | — | 1 lần/lượt xem, dùng chung cả hai phương án | 0/1 CN |
| Q-A3.1 — danh sách từ bản lưu sẵn | — | R | — | — | — | 120/ngày nếu chọn | Tối đa N NV để xét nếu phải quét; trả A_b dòng, minh họa đều ≈ 58 |
| Q-A3.2 — danh sách từ lịch sử | — | R | R | — | — | Cùng 120/ngày nếu chọn thay Q-A3.1 | Tối đa L lịch sử làm ứng viên, 0/1 giai đoạn/NV trên dữ liệu đúng; trả A_b dòng, sai R08 phải báo riêng |
| Q-J.1 — kiểm tra dữ liệu đồng bộ | — | R | R | — | — | 1/lượt job, mặc định 1/ngày | N NV và L dòng lịch sử trong toàn bộ mẫu; tạo N trạng thái đề xuất, đếm giai đoạn bao phủ từng NV |
| Q-J.2 — đồng bộ các giá trị khác | — | R/W (UPDATE) | R | — | — | 1/lượt job nếu dữ liệu hợp lệ | Xét N NV và lịch sử tương ứng; ghi U dòng nếu chỉ đổi giá trị khác. Nếu baseline ghi lại mọi NV thì N dòng được tác động, không gọi đó là U |

Q-A1.2 dùng kết quả trung gian không phải một bảng nghiệp vụ mới. CTE không lưu kết quả giữa các câu lệnh; nếu ghép lại CTE cho từng output, phải tính thêm lượt đọc nguồn tương ứng. Ma trận không giả định CTE được materialize hoặc tự tái sử dụng. Chi tiết cách trình bày các câu lệnh thay thế và ảnh hưởng chi phí ở tài liệu truy vấn.

Temporary table là một phương án giữ kết quả trung gian cần đánh giá tại #55, gồm cả chi phí ghi/đọc tempdb và tính nhất quán. Giữ nguyên baseline CTE, không mặc định bảng tạm nhanh hơn.

## 3. Nhận xét chi phí và khả năng thành điểm nghẽn

| Bảng / nghiệp vụ | Nhận xét |
|---|---|
| NHAN_VIEN | Được đọc theo lượt thường xuyên nhất trong ba KB do 120 lượt xem/ngày; bảng giả định chỉ khoảng 700 dòng. Tần suất cao hơn KB-A1 không tự chứng minh đây là nút thắt |
| LICH_HEN_PT / KB-A1 | Bảng lớn nhất trong tập A sử dụng. Lọc tháng/trạng thái và đối chiếu khoảng cho M_f buổi, sau đó nhóm/sắp xếp. Báo cáo ít lần nhưng có thể tiêu tốn nhiều CPU, đọc và bộ nhớ mỗi lần |
| LSCT / KB-A1, KB-A2 | Quy mô nhỏ hơn lịch, nhưng tham gia tra ngày nhiều lần và là dữ liệu tranh chấp khi điều chuyển/đặt lịch. Nút thắt có thể là khóa/chờ transaction, không chỉ I/O |
| HOA_HONG_CHI_NHANH | Khoảng 24 dòng ở mẫu ban đầu; dù tham chiếu nhiều lần theo buổi, chưa có căn cứ kết luận tự nó là nút thắt. Đếm khoảng vẫn cần thiết để không nhân tiền khi dữ liệu chồng |
| CHI_NHANH | 12 dòng, chủ yếu đọc theo PK để kiểm tra/hiển thị; không gán ưu tiên tối ưu cao chỉ vì xuất hiện trong nhiều thao tác |
| KB-A2 | Ghi thành công đúng 1 UPDATE + 1 INSERT LSCT. Chi phí có thể nằm ở tìm lịch vướng và duy trì tính nhất quán khi C đặt lịch đồng thời; ít dòng ghi không có nghĩa giao tác luôn rẻ |
| KB-A3 | Hai cách đọc khác số quan hệ tham gia; phương án nào có lợi còn phụ thuộc dữ liệu, chỉ mục và chi phí job. Không kết luận lọc MaCNHienTai luôn nhanh hơn |

Mức 24 báo cáo/tháng không có nghĩa mỗi lần chỉ xem một dòng; 120 lượt danh sách/ngày không có nghĩa mỗi lần quét toàn bộ CSDL. Chưa có execution plan, thống kê I/O, số đo chờ khóa hoặc thời gian, nên đây là nhận xét phân tích, không phải kết quả benchmark.

## 4. Chi phí duy trì MaCNHienTai riêng với KB-A3

Job QT-A05 chạy đầu ngày Asia/Saigon; đầu vào là ngày hiện tại áp dụng và lịch sử công tác. Một lượt cần xét N NV, tìm giai đoạn bao phủ từng NV và phát hiện chồng khoảng. Không có giai đoạn thì đề xuất NULL; có một thì đề xuất MaCN; nhiều hơn một phải báo lỗi dữ liệu, không tự chọn MIN/TOP 1.

Baseline cập nhật có điều kiện khác giá trị tác động U dòng, trong đó phải so sánh NULL đúng. Dù U = 0, vẫn có chi phí đọc/kiểm tra. Nếu truy vấn kiểm tra và cập nhật tính lại tập lịch sử hai lần, phải tính hai lần công việc đó, không chỉ đếm một lượt quét L. Ghi U dòng còn kéo theo log, khóa và kiểm tra FK của SQL Server; chưa định lượng bằng byte hoặc thời gian.

Với 120 lượt KB-A3/ngày, hai phương án là lựa chọn thay thế. Tổng chi phí thiết kế dùng bản lưu gồm các lượt đọc đó **cộng riêng** job mặc định 1 lần/ngày, giám sát và lần chạy lại khi lỗi; không cộng job vào 120 lượt, cũng không nhân job theo mỗi lượt xem. Nếu có r lần chạy lại/ngày, số lượt job là 1+r; r chưa có số liệu và không đặt một giả định tần suất mới.

Tại [Issue #63](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/63), phép so sánh phải tính cả chi phí đồng bộ/kiểm tra và chạy lại theo tải lựa chọn, không chỉ so sánh hai SELECT. Chưa thực hiện benchmark tại #51.

Yêu cầu theo dõi trạng thái, phát hiện lỗi, chạy lại an toàn và xác định dữ liệu đã đồng bộ cho ngày nào kế thừa #47. Schema hiện tại chưa có nơi lưu trạng thái này; Issue #51 chỉ phân tích, không bổ sung cột/bảng hay triển khai scheduler. Chi phí lưu/đọc log vận hành chưa định lượng khi cơ chế chưa được chọn.

## 5. Nội dung ưu tiên cho #55 và điểm cần thống nhất

1. Q-A1.1/Q-A1.2: tra hai khoảng ngày nhưng giữ một dòng/buổi; lọc lịch trước; bảo toàn danh sách bất thường và trạng thái báo cáo chưa đầy đủ. Cân nhắc đường truy cập theo MaNV/ngày, MaCN/ngày và tháng/trạng thái ở bước đề xuất, không tạo chỉ mục tại đây.
2. Q-A2.2/Q-A2.3 và cặp ghi Q-A2.4/Q-A2.5: chống chồng khoảng và phantom lịch đặt mới, thống nhất protocol đồng thời với C. Đây là yêu cầu bắt buộc của #55; không dùng kết quả một lần SELECT rời transaction làm bằng chứng đủ điều kiện ghi.
3. Q-A3.1/Q-A3.2, Q-J: so sánh tính đúng trên dữ liệu đồng bộ trước; xem cả chi phí duy trì lẫn đọc danh sách, không chỉ số bảng JOIN.

Owner A và C cần thống nhất cách giữ một trạng thái đọc nhất quán cho báo cáo nhiều output, protocol đồng thời khi đặt lịch/điều chuyển, và cách vận hành giám sát/chạy lại job. Phân bố lịch tương lai F_n, mức lệch tải giữa CN và tần suất retry chưa có số liệu; dùng biến thay vì tự chốt số. Những lựa chọn này thuộc triển khai/đánh giá sau, không thay đổi schema hay tần suất của #47.

## 6. Kiểm thử baseline

Các baseline đã được thực thi trong CSDL SQL Server riêng với mock đúng hợp đồng A–C: 29 ca PASS, gồm thiếu/chồng khoảng, lịch vướng, rollback, hai cách đọc danh sách, đồng bộ và chạy lại. Expected/actual, môi trường và giới hạn nằm ở mục 7 của [phân tích truy vấn](phan-tich-truy-van.md). Đây là kiểm thử chức năng một phiên, không phải bằng chứng chống race A–C hay benchmark.
