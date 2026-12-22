# Module A — Sinh dữ liệu GĐ2 bước 2.4

## 1. Phạm vi và số lượng

Nguồn: [Issue #59](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/59), [đề bài](../../../de.md), [phân công](../../phan-cong.md), [quyết định nhóm](../../quyet-dinh.md), [logic GĐ1](../../gd1/thiet-ke-tong.md), [quy trình A](../../gd1/a/quy-trinh.md), [vật lý #43](thiet-ke-vat-ly.md) và [giải pháp #55](giai-phap.md). Sau fetch ngày 22/12/2026, PR #86–#90 đã merge. Branch `a/gd2-module-a-data` dựa trên `main` tại `e1e2bc9`, bao gồm bản sửa `8b731cf` và đầy đủ thay đổi #43/#47/#51/#55; không sửa các file đã duyệt. PR báo cáo #91 đang mở ở trạng thái Draft; các file #59 chưa có trên main khi chuẩn bị PR dữ liệu.

| Bảng | Realistic | Large |
|---|---:|---:|
| CHI_NHANH | 12 | 12 |
| NHAN_VIEN | 700 | 70.000 |
| LICH_SU_CONG_TAC | 1.000 | 100.000 |
| HOA_HONG_CHI_NHANH | 24 | 24 |

Bộ Realistic đúng khối lượng dự kiến GĐ1 (12/~700/~1.000/~24). Large là **stress test**, không phải quy mô FitLife thực tế và không thay giả định tần suất #47/#51. Issue/đề yêu cầu ≥70.000 dòng ở bảng cần minh họa: Large đáp ứng cho NHAN_VIEN và LSCT, không ép danh mục 12 CN hoặc bảng mức hoa hồng lên 70.000 dòng trái quy mô nhóm. Realistic riêng không đáp ứng mục tiêu stress ≥70.000; không coi hai bộ là cùng workload thực tế.

Deliverable: [06_seed_a.sql](../../../sql/06_seed_a.sql), [03_seed_a.test.sql](../../../sql/tests/03_seed_a.test.sql), tài liệu này. Không có dump, danh sách INSERT từng dòng, dữ liệu C hoặc thay đổi schema/procedure/index. Các fixture lỗi của #55 độc lập; không dùng chúng làm dataset này.

## 2. Generator và cấu hình

SQL Server 2022 Express, set-based: tally từ CROSS JOIN 10 chữ số tạo số thứ tự, sinh hồ sơ rồi các giai đoạn bằng CROSS JOIN tối đa ba khoảng. Không dùng loop INSERT từng nhân viên. Sinh theo thứ tự CN → NV → LSCT → HHCN; NV.MaCNHienTai được tính trước từ tập lịch sử sẽ ghi, nên FK chỉ trỏ CN đã tạo. Transaction hoàn tác toàn bộ khi lỗi.

Thiết lập qua session context, không sửa source để đổi bộ:

| Khóa session context | Giá trị |
|---|---|
| A.Dataset | Realistic hoặc Large |
| A.Seed | Số nguyên 0..2.147.483.647 |
| A.ReferenceDate | Ngày ISO yyyy-MM-dd, từ 2001-01-01 tới 9998-01-01 |
| A.TargetDatabase | Tên chính xác của CSDL đích đã chọn |
| A.ReplicaDatabase | Chỉ validation: DB sinh lại cùng cấu hình để so mọi giá trị; bỏ qua/NULL nếu chưa có |

Generator chỉ nhận CSDL tên `FitLife_A59_*` và A.TargetDatabase trùng DB_NAME. Đích phải được chuẩn bị riêng với DDL A, bốn bảng không có dữ liệu, đủ PK/UQ/CHECK/FK được bật và trusted. Gặp dữ liệu có sẵn trả 51905, không DELETE, TRUNCATE hay ghi đè. Nếu cần chạy lại, chủ động tạo CSDL kiểm thử mới; script không tự xóa CSDL hay dữ liệu dự án. Quyền cần thiết gồm INSERT và IDENTITY_INSERT trên bảng A, không phải role ứng dụng chỉ EXEC procedure.

Ví dụ chạy bằng SQLCMD mode trên một CSDL kiểm thử **đã tạo mới**, giữ nguyên connection qua các batch:

```sql
USE FitLife_A59_Realistic_Review;
GO
:r sql/01_tables_a.sql
GO
EXEC sys.sp_set_session_context N'A.Dataset',N'Realistic';
EXEC sys.sp_set_session_context N'A.Seed',20261222;
EXEC sys.sp_set_session_context N'A.ReferenceDate',N'2026-12-22';
EXEC sys.sp_set_session_context N'A.TargetDatabase',N'FitLife_A59_Realistic_Review';
GO
:r sql/06_seed_a.sql
GO
:r sql/tests/03_seed_a.test.sql
```

Ví dụ file wrapper có thể chạy `sqlcmd -S ".\SQLEXPRESS" -E -d FitLife_A59_Realistic_Review -f 65001 -b -i <wrapper.sql>` từ repo root. Đổi A.Dataset thành Large và chọn một CSDL trống khác cho bộ Large; không chạy DDL lần nữa vào bảng đã có. Tất cả dữ liệu tên/địa chỉ/SĐT dùng chuỗi “mô phỏng”, “giả lập”, TEST-NV/TEST-CN; không dùng thông tin cá nhân thật hoặc số điện thoại có thể gọi nhầm. #43 không CHECK định dạng SĐT nên chuỗi TEST là hợp lệ với schema.

PK được cấp xác định theo số thứ tự bằng IDENTITY_INSERT trên bảng trống, không tắt ràng buộc, không đổi định nghĩa IDENTITY. Sau mỗi bảng IDENTITY_INSERT được OFF, kể cả khi lỗi. Cùng dataset/seed/ngày và phiên bản generator trên CSDL chuẩn bị mới cho cùng mọi cột, kể cả mã. Generator không gọi procedure đồng bộ vì procedure lấy ngày hiện tại máy SQL, khác với ngày tham chiếu tùy chọn; bản lưu sẵn được tính trực tiếp theo ngày tham chiếu.

## 3. Phân bố và mốc thời gian

| Thuộc tính | Realistic | Large | Lý do / giả định |
|---|---:|---:|---|
| PT | 520 | 52.000 | Tỷ lệ 520/700 theo GĐ1 |
| Lễ tân | 90 | 9.000 | Phân bổ thiết kế trong 180 người còn lại |
| Nhân viên bán hàng | 60 | 6.000 | Giữ cùng tỷ lệ khi scale ×100 |
| Quản lý chi nhánh | 30 | 3.000 | Không áp quy tắc mỗi CN chỉ một quản lý vì GĐ1 không chốt giới hạn đó |
| Đang làm / đã nghỉ | 630 / 70 | 63.000 / 7.000 | 10% theo ID chia hết 10, phục vụ NULL và lịch sử |
| Một / hai / ba khoảng công tác | 500 / 100 / 100 | 50.000 / 10.000 / 10.000 | Tổng lần lượt 1.000 và 100.000 khoảng |
| Từng chuyển CN | 200 | 20.000 | Nhóm 100 người chuyển hai lần và 100 chuyển một lần, đều là PT |
| PT chưa chuyển | 320 | 32.000 | Có cả PT hiện tại và đã nghỉ |
| PT đang làm | 468 | 46.800 | Phân bố thực tế với quy tắc nghỉ ở trên |

Chức vụ cố định theo ID, không ghi lại chức vụ trong lịch sử. CN đầu phân bổ vòng 12 CN và dịch theo seed; mỗi lần chuyển sang CN kế tiếp nên đích khác nguồn. Phân bố này có cấu trúc để tái lập, không phải mẫu ngẫu nhiên độc lập hay số liệu quan sát. Quy tắc nghỉ theo ID có thể làm CN chẵn/lẻ lệch; các số thực tế được báo cáo bên dưới, không khẳng định phân bố đều tuyệt đối hoặc dùng kết quả để suy hiệu năng sản xuất.

Gọi M là đầu tháng của ngày tham chiếu. Ngày tiếp nhận chung là M−12 tháng. Chuyển lần đầu của nhóm ba khoảng vào ngày 16 tháng M−2, chuyển cuối của nhóm có điều chuyển vào ngày 16 tháng M−1. Khoảng cũ kết thúc ngày 15, khoảng mới từ ngày 16: đúng hai biên và D/D+1. Người nghỉ kết thúc ngày cuối tháng M−1, không tạo khoảng tương lai. Người đang làm có khoảng cuối mở.

Mỗi CN có hai mức: đầu từ ngày tiếp nhận tới ngày 15 tháng M−1, mức sau từ ngày 16 tháng M−1 và mở; mức sau cao hơn 10.000 đồng. Không gap/chồng và bao phủ toàn bộ lịch sử được sinh. Đây là lịch sử đã xảy ra, không mô phỏng gửi yêu cầu hồi tố qua API #55.

Lương cơ bản: PT 9–12,5 triệu, lễ tân 7–10,5 triệu, bán hàng 7,5–11 triệu, quản lý 18–21,5 triệu đồng; là giả định dữ liệu, không chính sách lương mới. Mức mỗi buổi 80.000–140.000 cho kỳ cũ, 90.000–150.000 kỳ mới; seed điều chỉnh mức/sức chứa/lương/CN đầu bằng số học nguyên xác định. Tiền BIGINT, không âm; chi nhánh mở 06:00–22:00, sức chứa 100–300.

Với seed 20261222, ngày 2026-12-22: tiếp nhận 2025-12-01, các mốc chuyển 2026-10-16 / 2026-11-16, người nghỉ kết thúc 2026-11-30; mức mới từ 2026-11-16. MaCNHienTai khớp lịch sử ngày 22/12. Nếu dùng ngày tham chiếu quá khứ để phân tích, không bật job hiện tại làm thay đổi snapshot benchmark đó.

## 4. Hợp đồng bàn giao dữ liệu cho C

A sinh độc lập, không tạo/sửa LICH_HEN_PT hoặc dữ liệu chính thức B/C. C dùng MaNV và **khoảng công tác tại NgayTap**, không dùng MaCNHienTai để chọn PT cho lịch sử. Handoff gồm các kết quả đọc sau (không commit file xuất lớn):

```sql
SELECT n.MaNV,n.HoTen,n.ChucVu,s.MaCN,s.NgayBatDau,s.NgayKetThuc
FROM dbo.NHAN_VIEN n JOIN dbo.LICH_SU_CONG_TAC s ON s.MaNV=n.MaNV
WHERE n.ChucVu=N'PT'
ORDER BY n.MaNV,s.NgayBatDau;
SELECT MaCN,NgayBatDau,NgayKetThuc,MucHoaHongMoiBuoi
FROM dbo.HOA_HONG_CHI_NHANH ORDER BY MaCN,NgayBatDau;
```

Mẫu lấy PT hợp lệ cho CN/ngày (caller cấp @MaCN INT, @NgayTap DATE):

```sql
SELECT n.MaNV,n.HoTen,g.MaCN,h.Muc
FROM dbo.NHAN_VIEN n
CROSS APPLY
 (SELECT COUNT_BIG(*) AS Cnt,MIN(s.MaCN) AS MaCN
  FROM dbo.LICH_SU_CONG_TAC s WHERE s.MaNV=n.MaNV AND s.NgayBatDau<=@NgayTap
    AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@NgayTap))g
CROSS APPLY
 (SELECT COUNT_BIG(*) AS Cnt,MIN(hh.MucHoaHongMoiBuoi) AS Muc
  FROM dbo.HOA_HONG_CHI_NHANH hh WHERE hh.MaCN=g.MaCN AND hh.NgayBatDau<=@NgayTap
    AND (hh.NgayKetThuc IS NULL OR hh.NgayKetThuc>=@NgayTap))h
WHERE n.ChucVu=N'PT' AND g.Cnt=1 AND g.MaCN=@MaCN AND h.Cnt=1
ORDER BY n.MaNV;
```

Đếm mọi giai đoạn của NV trước lọc CN để không che chồng khoảng ở CN khác. Ngày phải nằm trong khoảng bao phủ được bàn giao; ngoài đó không tự dùng CN/mức hiện tại thay thế. C vẫn phải sinh MaGHV/gói hợp lệ, giờ tròn, buổi một giờ nằm trong giờ CN, không trùng lịch, trạng thái đúng và tuân [protocol A–C](protocol-a-c.md) khi ghi đồng thời. Query trên chỉ chọn ứng viên nhân sự/mức, không thay các kiểm tra nghiệp vụ C.

KB-A1: dữ liệu A đã có chuyển CN/đổi mức/bao phủ để tính lịch sử; cần lịch hoàn thành C thật để chạy báo cáo hoa hồng và đo #63, chưa có tổng hoa hồng thực tế ở #59. KB-A2: có PT đang làm, khoảng hiện tại mở và không hẹn thay đổi ở ngày tham chiếu; kiểm tra lịch vướng cần C, API lấy ngày máy SQL nên chỉ smoke API khi ngày thực thi phù hợp snapshot. KB-A3: cả bản lưu và lịch sử đã nhất quán theo ngày tham chiếu; validation và thống kê xác nhận R07. Không cài scheduler vào CSDL dữ liệu snapshot. Không dùng mock C hoặc chạy lại fixture #55 trong các DB dataset chính này.

## 5. Validation độc lập

Script kiểm tra row count; metadata PK/UQ/CHECK/FK và trạng thái trusted/enabled; DBCC CHECKCONSTRAINTS; trùng AK; khoảng chồng LSCT/HHCN bằng running maximum của ngày kết thúc trước đó (không chỉ LAG một dòng); MaCNHienTai theo ngày; mỗi NV có lịch sử; tỷ lệ chức vụ/nghỉ việc; số khoảng mỗi NV; không khoảng bắt đầu tương lai; mức bao phủ lịch sử không gap. Vi phạm trả THROW 51920–51935, không chỉ in thống kê.

Output gồm số dòng, chức vụ, CN × chức vụ, đang làm/nghỉ, phân bố số khoảng/NV và số NV từng chuyển. Các thống kê không làm thay đổi dữ liệu. Khi có A.ReplicaDatabase, so **tất cả cột của cả bốn bảng bằng EXCEPT hai chiều** giữa hai DB độc lập; không dùng checksum làm bằng chứng duy nhất. Đổi seed có thể thay giá trị nhưng không đổi số dòng/phân bố quy định. Kiểm tra tái lập cần bộ đôi DB, không thể chứng minh chỉ từ một bảng thống kê.

## 6. Kết quả thực thi

SQL Server 2022 Express trên `.\SQLEXPRESS`; seed 20261222, ngày tham chiếu 2026-12-22. Hai dataset chạy trên DB riêng, mỗi bộ có thêm DB sinh lại cùng cấu hình; còn một DB Realistic seed 20261223 để thử phân biệt seed. Harness cục bộ `%TEMP%/fitlife-a59-review.ps1`, kết quả `%TEMP%/fitlife-a59-results.json`. Không cài generator thành procedure hoặc job. Thời gian bên dưới là stopwatch cho lệnh sinh (gồm giao tiếp client), một lần chạy từng bộ, **không phải benchmark truy vấn #63**.

| Bộ / bản | CSDL kiểm thử | Thời gian sinh (ms) | Data allocated MiB | Log allocated MiB | Data used MiB |
|---|---|---:|---:|---:|---:|
| Realistic 1 | FitLife_A59_Realistic1_aff1ee8c | 132 | 8 | 8 | 3,5625 |
| Realistic 2 | FitLife_A59_Realistic2_700dac42 | 145 | 8 | 8 | 3,5625 |
| Large 1 | FitLife_A59_Large1_0c891c6a | 1111 | 72 | 72 | 15,5 |
| Large 2 | FitLife_A59_Large2_647e8aa2 | 1064 | 72 | 72 | 15,5 |

Allocated đo từ sys.database_files (size × 8 KiB), Data used từ FILEPROPERTY(SpaceUsed); đây là file DB gồm overhead/PK/UQ, không phải dung lượng CSV hoặc chỉ riêng payload. Data+log cấp phát: Realistic 16 MiB, Large 144 MiB mỗi DB. Không cài index ứng viên #55 trong DB này. Không suy tốc độ tăng tuyến tính từ các thời gian trên.

| Số dòng expected/actual | Realistic | Large | Kết quả |
|---|---|---|---|
| CN / NV / LSCT / HHCN | 12/700/1000/24 → 12/700/1000/24 | 12/70000/100000/24 → 12/70000/100000/24 | PASS cả hai bản mỗi bộ |
| Đang làm / nghỉ | 630/70 → 630/70 | 63000/7000 → 63000/7000 | PASS |
| PT / lễ tân / bán hàng / quản lý | 520/90/60/30 → đúng | 52000/9000/6000/3000 → đúng | PASS |
| NV có 1/2/3 khoảng | 500/100/100 → đúng | 50000/10000/10000 → đúng | PASS |
| Đã từng chuyển | 200 → 200 | 20000 → 20000 | PASS |

Nhân viên đang làm theo CN 1→12, từ truy vấn thực tế: Realistic **56,48,56,49,57,49,57,48,57,48,57,48** (tổng 630); Large **5666,4833,5666,4834,5667,4834,5667,4833,5667,4833,5667,4833** (tổng 63.000). Validation trả thêm phân bố theo chức vụ trong từng CN, không mặc định tổng NV/CN bằng nhau.

Các test lỗi chỉ chạy trong transaction riêng của DB kiểm thử rồi rollback, không giữ fixture bất thường trong dataset chính. Mỗi lần validation cuối cùng trên dữ liệu chính đều PASS. Lần đầu kiểm tra vòng đời bảng tạm phát hiện tên temp còn tồn tại qua ChangeDatabase trên cùng connection; đã sửa dùng namespace #A59 và dọn bảng tạm riêng trước tạo, rồi chạy lại đầy đủ. Không sửa constraint hoặc bỏ qua lỗi để sinh đủ dòng.

### Expected / actual của harness


| Test | Expected | Actual | Result |
|---|---|---|---|
| Realistic copy1 counts and validation | 12,700,1000,24;PASS | 12,700,1000,24;PASS | PASS |
| Realistic copy1 refuses populated DB | 51905;rows unchanged | True;1000/1000 | PASS |
| Realistic copy2 counts and validation | 12,700,1000,24;PASS | 12,700,1000,24;PASS | PASS |
| Realistic same seed exact reproduction | all four tables equal both directions | PASS | PASS |
| Realistic copy2 refuses populated DB | 51905;rows unchanged | True;1000/1000 | PASS |
| Large copy1 counts and validation | 12,70000,100000,24;PASS | 12,70000,100000,24;PASS | PASS |
| Large copy1 refuses populated DB | 51905;rows unchanged | True;100000/100000 | PASS |
| Large copy2 counts and validation | 12,70000,100000,24;PASS | 12,70000,100000,24;PASS | PASS |
| Large same seed exact reproduction | all four tables equal both directions | PASS | PASS |
| Large copy2 refuses populated DB | 51905;rows unchanged | True;100000/100000 | PASS |
| Validation rejects stale cache | 51928 | True | PASS |
| Validation rejects overlap | 51926 | True | PASS |
| Validation rejects rate overlap | 51927 | True | PASS |
| Validation rejects disabled constraints | 51923 | True | PASS |
| Different seed changes values | CN or salary differs | 6/5;12000000/11500000 | PASS |
| Reproduction comparison detects different seed | 51935 | True | PASS |
| Explicit target mismatch rejected | 51901 | True | PASS |
| Realistic copy1 final clean validation | PASS after fault-fixture rollback | PASS | PASS |
| Realistic copy2 final clean validation | PASS after fault-fixture rollback | PASS | PASS |
| Large copy1 final clean validation | PASS after fault-fixture rollback | PASS | PASS |
| Large copy2 final clean validation | PASS after fault-fixture rollback | PASS | PASS |

Tổng: **21 PASS, 0 FAIL**; gồm validation cuối trên cả bốn bản sau rollback fixture lỗi.

### Kiểm tra lại trước khi mở PR dữ liệu (22/12/2026)

Đã đối chiếu log gốc `%TEMP%/fitlife-a59-results.json`: đủ 21 kết quả PASS, 0 FAIL, khớp bảng expected/actual và bốn bộ số dòng trên. Hai file SQL không thay đổi so với phiên bản tạo các kết quả này.

Lần chạy lại bằng harness `%TEMP%/fitlife-a59-recheck.ps1` trên DB mới `FitLife_A59_Realistic1_cec47483` **không hoàn tất**: lệnh sinh timeout ở giới hạn client 180 giây khi chờ `RESOURCE_SEMAPHORE`. Chẩn đoán tại thời điểm chờ ghi nhận yêu cầu memory grant 9.704 KiB, semaphore khả dụng 8.160 KiB và `process_physical_memory_low = 1`. Log lần thử riêng `%TEMP%/fitlife-a59-recheck-results.json` chưa có ca hoàn tất; không ghi nhận PASS cho lần chạy này và không thay thế log 21 PASS gốc. Sau hủy lệnh, truy vấn kiểm tra bốn bảng trả `0/0/0/0`, xác nhận transaction không để lại dữ liệu dở dang. Không thay cấu hình máy chủ, schema, generator hoặc validation để né giới hạn môi trường.

Cần chạy lại đầy đủ khi môi trường có đủ bộ nhớ trước khi xác nhận kết quả tái kiểm thử hiện tại. Các thời gian và dung lượng ở bảng trên vẫn là lần chạy thành công gốc, không phải số đo mới hoặc benchmark #63.


## 7. Đối chiếu acceptance criteria và việc còn lại

| Tiêu chí #59 | Hiện trạng |
|---|---|
| Sinh ≥70.000 dòng ở bảng cần minh họa | Large: NV 70.000, LSCT 100.000; CN và mức giữ 12/24 theo nghiệp vụ |
| Kiểm tra toàn vẹn FK | Bật/trusted suốt khi sinh, DBCC và validation trên cả hai bộ PASS |
| Tái lập và không ghi đè | So toàn bộ giá trị hai chiều giữa các bản sinh lại PASS; đích có dữ liệu bị 51905, không xóa |
| Bàn giao C độc lập | Query ứng viên PT theo CN/ngày và khoảng mức ở mục 4; không tạo dữ liệu C |

Bằng chứng chức năng gốc của generator và validation đạt 21 PASS; lần tái kiểm thử hiện tại bị chặn bởi cấp phát bộ nhớ như mục 6, chưa xác nhận chạy lại toàn bộ thành công. Cần owner review các giả định phân bổ 90/60/30 cho ba chức vụ còn lại, tỷ lệ nghỉ 10% và cấu trúc dữ liệu có tính quy luật trước khi dùng cho stress/benchmark. Chưa có dữ liệu lịch C nên chưa chạy báo cáo hoa hồng hoặc kiểm tra lịch vướng tích hợp. Bộ lớn không thay tần suất thực tế của nhóm. #63 phải dùng workload/lịch C phù hợp và tính cả chi phí đồng bộ; #59 không thực hiện benchmark. Ba deliverable được đưa vào PR riêng với `Refs #59` để owner review; không tự merge hoặc đóng issue.
