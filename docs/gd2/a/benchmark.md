# Module A — Đo hiệu năng và phân tích

## 1. Mục tiêu và trạng thái

[Issue #63](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/63), yêu cầu nghiệm thu [#80](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/80): đo đường tra khoảng công tác và tính hoa hồng có/không index ứng viên, giữ nguyên kết quả nghiệp vụ. Căn cứ: [giải pháp #55](giai-phap.md), [dữ liệu #59](sinh-du-lieu.md), [baseline #51](phan-tich-truy-van.md), [hợp đồng A–C](../../phan-cong.md), [quyết định nhóm](../../quyet-dinh.md) và [quy trình A](../../gd1/a/quy-trinh.md).

**Đã đo thực tế trên SQL Server với mock C; benchmark chính thức bằng dữ liệu C vẫn BLOCKED.** Sau fetch ngày 22/12/2026, main ở `49c8d8e` (đã merge PR #90/#92); PR #93/#94 vẫn mở và không bị cập nhật bởi task này. Không có branch/PR/DDL/generator C trong các remote đã fetch; issue [#45](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/45) và [#61](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/61) còn OPEN, chưa có bình luận bàn giao. Không sử dụng CSDL dự án hoặc dữ liệu mock của các test cũ như dữ liệu C chính thức.

Đo trên branch `a/gd2-module-a-benchmark` từ main; không đưa implementation NT35 chưa merge vào phép đo. Schema gốc, procedure báo cáo/điều chuyển và index trên main không thay đổi. File audit local có trước được giữ ngoài commit.

## 2. Môi trường và phương pháp

| Thuộc tính | Giá trị thực tế |
|---|---|
| Engine | SQL Server 2022 Express 16.0.1000.6, instance `.\SQLEXPRESS` |
| Host do SQL báo cáo | 8 logical CPU; physical_memory_kb=24.860.324; không coi đây là số core/memory Express thực sự được dùng |
| Cấu hình instance giữ nguyên | MAXDOP=0; cost threshold=5; max server memory=2.147.483.647 MB là giá trị cấu hình, không phải RAM được cấp |
| Database | Compatibility level và các option được lưu trong results.json; tạo mới riêng từng bộ, không dùng DB dự án |
| Client | PowerShell 7.7.1, System.Data.SqlClient; Windows Integrated Security; Encrypt=True, TrustServerCertificate=True **chỉ cho instance test local** |
| Đồ thị | Python 3.12, matplotlib 3.11.2; ảnh plan dựng từ XML runtime thật, không phải ảnh chụp SSMS |
| Preflight | Đúng Express 16.x; không có cảnh báo physical/virtual memory low lúc bắt đầu |

Mỗi dataset chỉ sinh một lần. A = không có **index ứng viên bổ sung**, B = có index ứng viên. Thứ tự **A–B–B–A**, mỗi block có 2 warm-up và 5 mẫu đo cho mỗi workload: tổng **10 mẫu/biến thể/workload/dataset**, 200 mẫu đo. Không có DBCC FREEPROCCACHE/DROPCLEANBUFFERS, không đổi cấu hình server, không chạy workload kiểm thử khác có chủ ý trong lúc đo. Đây là warm-cache, một client, shared instance; không phải cold-cache hay benchmark throughput/concurrency.

Mỗi command bật `SET STATISTICS IO, TIME ON`; log gốc được giữ. Logical reads là tổng trường logical reads thường của các bảng và temp/worktable trong command, không cộng lặp một tổng đã tổng hợp. CPU/elapsed lấy **execution-time message cuối của outer sp_executesql**, bao trọn workload, không cộng các thời gian con trong procedure. Parse/compile có trong log nhưng không được cộng vào bảng execution time. Giá trị 0 ms phản ánh độ phân giải bộ đếm, không có nghĩa truy vấn miễn phí; median 15,5 ms là trung vị của các số đo ms nguyên.

Client tiêu thụ đầy đủ cả ba result set báo cáo. Elapsed của SQL có thể bao gồm chờ client nhận kết quả; client wall time cũng lưu riêng trong JSON. Không rút gọn output để tạo kết quả thuận lợi. Actual plan được thu bằng `SET STATISTICS XML ON` **ở lần chạy riêng**, không đưa overhead thu plan vào 200 mẫu đo. Toàn bộ mẫu có physical reads=0; không suy ra tác động lên I/O đĩa lạnh.

UPDATE STATISTICS FULLSCAN được chạy trước block đầu; sau đó giữ cách chạy tự nhiên, tạo/bỏ ứng viên chỉ trong DB test. Warm-up dùng PT trước báo cáo toàn hệ thống ở cả hai biến thể. Điều này giữ thứ tự compilation nhất quán, nhưng chưa bao phủ mọi tình huống parameter sensitivity.

## 3. Dataset, phân bố và tính đúng đắn

| Bảng | Realistic | Large |
|---|---:|---:|
| CHI_NHANH | 12 | 12 |
| NHAN_VIEN | 700 | 70.000 |
| LICH_SU_CONG_TAC | 1.000 | 100.000 |
| HOA_HONG_CHI_NHANH | 24 | 24 |
| LICH_HEN_PT **mock** | 87.000 | 87.000 |

A dùng nguyên [generator #59](../../../sql/06_seed_a.sql), seed **20261222**, ngày tham chiếu **2026-12-22**. Giữ tỷ lệ chức vụ và 1/2/3 khoảng trên mỗi NV theo #59; Large là stress test số NV/khoảng, không phải quy mô nhân sự thực tế. Không tăng số khoảng mỗi NV: trung bình vẫn 1,43; không đại diện cho một PT có hàng trăm lần chuyển.

Mock tạo riêng bằng [01_mock_c.sql](../../../sql/benchmark/01_mock_c.sql), đúng sáu cột đọc đã thống nhất, PK MaLH, FK MaNV/MaCN hoạt động và CHECK trạng thái. Không có MaGHV, gói PT, luồng trừ buổi hoặc các index/trigger C chính thức; độ rộng hàng và kế hoạch có thể khác C thật. Không sửa module C. 87.000 là khối lượng fixture theo giả định tháng của nhóm, **không thay thế yêu cầu ≥70.000 dòng C thật**.

Mỗi bộ có 78.300 lịch hoàn thành (90%), 6.090 hủy (7%), 2.610 đang đặt (3%), tất cả trong **11/2026**. Tỷ lệ 90/7/3 là fixture để kiểm tra bộ lọc và cờ tạm tính, không thay giả định tần suất nhóm. Dữ liệu có cấu trúc, không phải phân bố ngẫu nhiên độc lập. Có 520 PT xuất hiện ở Realistic và 2.900 PT ở Large; Large không đặt lịch cho toàn bộ 52.000 PT. Cùng 87.000 lịch giúp khảo sát hai kích thước A nhưng phân bố PT khác; không kết luận bộ large phải chậm gấp 100 lần.

Ngày/slot được sinh có thứ tự, tối đa sáu slot không chồng/ngày (06:00, 08:00, …, 16:00). Chi nhánh lấy từ LSCT tại ngày tập, không từ MaCNHienTai. Cả hai bộ có PT chuyển giữa tháng; mức thay đổi từ 16/11. Ví dụ PT **MaNV=1**: CN4 đến hết 15/11, CN5 từ 16/11; tra hai ngày 10/11 và 20/11 trả CN4/CN5. Hồ sơ hiện tại ở CN5, không dùng giá trị đó để gán lịch đầu tháng.

| Đối chiếu nghiệp vụ | Realistic | Large |
|---|---:|---:|
| PT1: số buổi hoàn thành | 180 | 30 |
| PT1: tổng hoa hồng | 22.500.000 đồng | 3.750.000 đồng |
| PT1: số nhóm chi nhánh | 2 | 2 |
| Báo cáo toàn hệ thống: chi tiết | 78.300 | 78.300 |
| Báo cáo toàn hệ thống: nhóm PT/CN | 720 | 4.077 |

Hai truy vấn PT giữa hai dataset **không có cùng số dòng trả về**, nên chỉ so sánh A/B trong từng dataset. Báo cáo PT1 đầy đủ, không tạm tính vì fixture PT1 không có lịch chờ; báo cáo toàn hệ thống có 2.610 lịch chờ đã qua giờ nên tạm tính. Mọi báo cáo trên fixture sạch có 0 bất thường. Số buổi/tiền còn được kiểm tra độc lập bằng nguồn trạng thái 2 và mức theo ngày, không chỉ so hai output có thể cùng sai.

Harness so **toàn bộ giá trị và thứ tự của mọi result set** trước/sau index, chỉ bỏ ThoiDiemBaoCao vốn thay đổi theo lần gọi. Không bỏ cờ ChuaDayDu/TamTinh, số lịch chờ, tiền hoặc chi tiết. Snapshot XML có thứ tự theo PK của cả năm bảng trước/sau bốn block phải trùng chính xác mọi cột. Probe ghi luôn ROLLBACK, không INSERT nên không làm trôi bộ đếm IDENTITY. Không chạy job sync làm đổi snapshot dữ liệu tham chiếu.

## 4. Truy vấn và index được thử

[02_queries.sql](../../../sql/benchmark/02_queries.sql) giữ cùng câu SQL/tham số ở cả A/B:

| Mã | Công việc | Tham số / số dòng |
|---|---|---|
| A63_CURRENT | Lấy khoảng công tác hiện tại để phục vụ điều chuyển | MaNV=1, ReferenceDate=22/12/2026; 1 dòng |
| A63_AT_DATE | Đếm khoảng và lấy CN tại hai ngày dạy | MaNV=1; 10/11 và 20/11/2026; 2 dòng |
| A63_MONTH_PT | Gọi nguyên a_TinhHoaHong cho PT chuyển giữa tháng | 2026/11, MaNV=1, MaCN=NULL; đủ header/nhóm/chi tiết |
| A63_MONTH_ALL | Gọi nguyên a_TinhHoaHong không lọc PT/CN | 2026/11, hai filter NULL; đủ ba output |
| W_CLOSE_HISTORY | Probe chi phí UPDATE NgayKetThuc rồi ROLLBACK | MaNV=1, ngày cuối 22/12; 1 dòng bị tác động trong transaction |

CURRENT dùng `NgayBatDau<=@ReferenceDate AND (NgayKetThuc IS NULL OR NgayKetThuc>=@ReferenceDate)`, không TOP 1 che chồng khoảng. AT_DATE giữ COUNT_BIG để phát hiện nhiều khoảng. Procedure hoa hồng giữ OUTER APPLY, temp table, SERIALIZABLE và cơ chế báo cáo bất thường; không sửa [02_procs_a.sql](../../../sql/02_procs_a.sql) hoặc ép INDEX/join hint.

```sql
-- A: PK/UQ đã duyệt vẫn hoạt động; không có IX_A63_LSCT_Coverage.
-- B: thêm trong CSDL benchmark riêng.
CREATE NONCLUSTERED INDEX IX_A63_LSCT_Coverage
ON dbo.LICH_SU_CONG_TAC(MaNV, NgayBatDau)
INCLUDE(MaCN, NgayKetThuc);
```

Baseline đã có UNIQUE(MaNV,NgayBatDau) trên LSCT và UNIQUE(MaCN,NgayBatDau) trên HHCN. **A không phải heap/không index.** Không xóa/disable hai UQ để tạo lợi thế giả. Thử nghiệm đo lợi ích *bao phủ thêm* so với đường truy cập theo khóa đã có, không đo riêng lợi ích thêm tiền tố từ con số 0. Ứng viên trùng tiền tố UQ là có chủ ý trong DB test; chưa bổ sung vào script index production #55.

MaNV đứng đầu cho điều kiện bằng, NgayBatDau sau cho miền ngày; NgayKetThuc là điều kiện kiểm tra bổ sung, MaCN là output/tổng hợp. INCLUDE tránh phải lấy hai cột này từ clustered PK. MaLSCT đã được mang theo bởi clustered key nên không INCLUDE lại. Không filtered theo khoảng hiện tại vì cần tra lịch sử. HHCN chỉ 24 dòng, không tạo thêm index trùng; không tạo/sửa index C. Ứng viên NHAN_VIEN(MaCNHienTai) của #55 không phục vụ trực tiếp hai nghiệp vụ đang đo, không được bật để trộn tác động hoặc tuyên bố đã nghiệm thu KB-A3.

## 5. Kết quả đo

Các số là **median của 10 mẫu**, `A → B`; elapsed kèm `[min,max]`, đơn vị ms. Logical reads đếm trang 8 KB, không phải số dòng. Mẫu gốc, CPU/elapsed min/max và client time nằm trong [results.json](img/a63-mock-20261222/results.json) và [summary.csv](img/a63-mock-20261222/summary.csv).

### 5.1. Realistic + mock C

| Workload | Logical reads A → B | CPU A → B | Elapsed A [min,max] → B [min,max] | Dòng trả về |
|---|---:|---:|---|---|
| CURRENT | 6 → 2 | 0 → 0 | 0 [0,0] → 0 [0,0] | 1 |
| AT_DATE | 14 → 4 | 0 → 0 | 0 [0,0] → 0 [0,0] | 2 |
| MONTH_PT | 2.968 → 2.068 | 15,5 → 15,5 | 27,5 [24,30] → 24,5 [23,33] | 1 / 2 / 180 |
| MONTH_ALL | 851.194 → 634.374 | 1.117 → 1.031,5 | 1.592,5 [1.528,1.738] → 1.465,5 [1.381,1.792] | 1 / 720 / 78.300 |
| W_CLOSE_HISTORY | 6 → 8 | 0 → 0 | 0 [0,0] → 0 [0,0] | 1; luôn rollback |

### 5.2. Large + mock C

| Workload | Logical reads A → B | CPU A → B | Elapsed A [min,max] → B [min,max] | Dòng trả về |
|---|---:|---:|---|---|
| CURRENT | 8 → 2 | 0 → 0 | 0 [0,0] → 0 [0,0] | 1 |
| AT_DATE | 14 → 4 | 0 → 0 | 0 [0,0] → 0 [0,0] | 2 |
| MONTH_PT | 1.036 → 886 | 16 → 15,5 | 22 [20,29] → 25 [22,27] | 1 / 2 / 30 |
| MONTH_ALL | 933.200 → 712.970 | 1.070,5 → 874,5 | 1.588,5 [1.502,1.775] → 1.467,5 [1.365,1.872] | 1 / 4.077 / 78.300 |
| W_CLOSE_HISTORY | 8 → 8 | 0 → 0 | 0 [0,1] → 0 [0,0] | 1; luôn rollback |

![Phân bố logical reads và elapsed từ từng mẫu](img/a63-mock-20261222/io-time-comparison.png)

Reads toàn báo cáo giảm khoảng 25,47% trên Realistic và 23,60% trên Large. Median CPU/elapsed toàn báo cáo cũng thấp hơn trong lần chạy này, nhưng khoảng elapsed chồng nhau, với mẫu có index còn cao hơn mẫu chậm nhất baseline. Riêng MONTH_PT/Large elapsed median tăng 22 → 25 ms dù reads giảm. Không kết luận mọi truy vấn nhanh hơn, không dùng một lần elapsed để quyết định hoặc suy SLA production. Truy vấn điểm có CPU/elapsed 0 ms chưa cung cấp độ phân giải đủ để kết luận lợi ích latency.

## 6. Actual Execution Plan và nguyên nhân

Đã lưu **64 file .sqlplan**, 20 ảnh cây toán tử đại diện, 4 ảnh sort-spill và 1 biểu đồ. [Danh mục plan](img/a63-mock-20261222/README.md) dẫn tới ảnh/XML; [plan-index.json](img/a63-mock-20261222/plan-index.json) giữ toán tử, counter, tham số và warning của các statement. Ảnh cây chọn statement phân loại có nhiều toán tử nhất; XML giữ cả statement header/group/detail. Operator không có runtime counter được ghi n/a, không biến thành số 0 hoặc dùng estimate thay số thực đo.

### 6.1. Seek và key lookup

Baseline dùng Index Seek trên UQ_LICH_SU_CONG_TAC_MaNV_NgayBatDau, rồi Key Lookup qua PK_LICH_SU_CONG_TAC để lấy MaCN/NgayKetThuc. Có ứng viên, optimizer tự chọn Index Seek trên IX_A63_LSCT_Coverage và bỏ lookup LSCT. Điều kiện ngày cuối vẫn là residual/filter; không có nghĩa hai biên đều trở thành seek predicate.

Trong actual plan MONTH_ALL, baseline có **108.490 lookup LSCT** ở Realistic và **110.105** ở Large; có index không còn lookup này. Số lookup lớn hơn 78.300 buổi vì một NV có nhiều ngày đầu cần đọc rồi kiểm tra ngày cuối. Tổng reads LSCT của một command đại diện giảm 373.850 → 157.030 ở Realistic, 377.400 → 157.170 ở Large. Đây là bằng chứng gắn thay đổi đường truy cập với I/O, mạnh hơn chỉ nhìn elapsed.

![Large trước index: seek và lookup](img/a63-mock-20261222/Large-Without-A63_MONTH_ALL-actual.png)

![Large sau index: seek bao phủ](img/a63-mock-20261222/Large-With-A63_MONTH_ALL-actual.png)

### 6.2. Scan, join và độ nhạy tham số

Cả hai biến thể trong statement phân loại dùng Nested Loops; lịch mock được Clustered Index Scan do chỉ có PK MaLH. NHAN_VIEN được seek theo PK; CN và bảng mức nhỏ được scan lặp trong loops. Scan bảng 12 CN/24 mức không tự nó là lỗi, nhưng số lần lặp rất lớn: trong command MONTH_ALL, HHCN có 156.600 reads ở cả A/B, CN có 156.601; candidate LSCT không loại các chi phí đó. Reads NHAN_VIEN là 156.600 trên Realistic và 234.900 trên Large; C là 607 ở cả hai. Phần còn lại gồm temp table của báo cáo; tổng reads không được quy hết về LSCT.

Actual XML MONTH_ALL ghi **ParameterCompiledValue @MaNV=(1)** nhưng **ParameterRuntimeValue=NULL**, vì PT chạy trước báo cáo toàn hệ thống. Một plan Realistic/With dự kiến khoảng 72 dòng nhưng thực tế phân loại 78.300. Đây là bằng chứng plan reuse/ước lượng lệch trong thứ tự đã đo; chưa chứng minh một biện pháp như RECOMPILE hay tách procedure sẽ tốt hơn. Không sửa procedure hoặc gắn hint để làm số đẹp. Khi có C thật, cần đo thêm thứ tự compile khác, tham số PT/CN đại diện và các phân bố phù hợp trước khi đề xuất thay implementation.

### 6.3. Sort và tempdb

Output nhóm có Sort/Stream Aggregate; output chi tiết scan #PhanLoai rồi Sort theo MaNV,NgayTap,MaLH. Actual plan chi tiết MONTH_ALL trên Large ghi **SpillToTempDb level 2**, granted/used 1.024 KB. Plan baseline ghi writes/reads tempdb 654/654; plan có index 662/662. Candidate LSCT không cung cấp thứ tự cho output chi tiết và không khắc phục spill này. Những counter này thuộc **lần thu actual plan riêng**, không cộng vào logical reads hoặc elapsed của các mẫu đo khác.

![Warning sort thực tế sau index](img/a63-mock-20261222/Large-With-detail-sort-spill.png)

Không dùng phần trăm cost ước lượng trong plan để thay số CPU/IO thực đo. Chưa thử index C, cấu hình memory, partition hoặc sửa ORDER BY; các thay đổi đó cần đánh giá riêng và phối hợp owner, không thuộc commit này.

## 7. Chi phí ghi, dung lượng và lựa chọn

| Chi phí ứng viên bổ sung | Realistic | Large |
|---|---:|---:|
| Used pages của candidate, quy đổi KB | 40 | 2.392 |
| Reserved KB | 200 | 2.504 |
| UQ LSCT hiện có: used KB để đối chiếu | 40 | 1.704 |
| Log bytes cho probe UPDATE: A → B | 272 → 440 | 272 → 440 |

Dung lượng lấy từ sys.dm_db_partition_stats; used/reserved là số trang sử dụng/được dành, không phải kích thước dữ liệu payload hay toàn CSDL. Metadata từng block có trong results.json. Index thêm một bản sao tiền tố UQ và hai cột INCLUDE. Đổi NgayKetThuc khi đóng giai đoạn phải duy trì thêm index; probe ghi nhận thêm 168 log bytes cho giao tác mẫu. INSERT giai đoạn và sửa MaCN cũng phải duy trì index; chưa đo chi phí riêng của INSERT, build/rebuild, page split hoặc ghi đồng thời nên không suy ra hệ số ghi toàn hệ thống.

Probe chỉ đo một UPDATE trong transaction được rollback, không phải toàn a_DieuChuyenPT, không bao gồm applock/kiểm tra lịch C, COMMIT bền vững hoặc hạ tầng log/retry. Logical reads probe tăng 6 → 8 ở Realistic, giữ 8 ở Large; không khẳng định mọi loại ghi tăng cùng tỷ lệ. Một vài ms/0 ms trong probe không đủ kết luận overhead latency nhỏ hay lớn.

**Quyết định đề xuất:** giữ PK/UQ đã duyệt; giữ index bao phủ như **ứng viên trong bộ benchmark**, chưa đưa vào deployment production. Dữ liệu mock chứng minh giảm lookup/reads, đổi lại thêm lưu trữ/ghi; chưa đủ chốt giữ bản sao tiền tố ở workload C thật. Có thể xem xét bao phủ ngay index unique hiện có thay vì giữ hai index cùng tiền tố ở thiết kế sau, nhưng cần owner duyệt và đo riêng; task này không sửa/drop constraint/index gốc.

Chưa có benchmark KB-A3, index MaCNHienTai hoặc tổng chi phí duy trì cache/scheduler. Vì vậy không dùng kết quả này để kết luận nên giữ phi chuẩn hóa MaCNHienTai hay nghiệm thu toàn bộ trade-off của phương án đó. Tần suất điều chuyển/báo cáo thấp không làm chi phí mỗi báo cáo 78.300 dòng trở thành thấp.

## 8. Tái lập và nhận dữ liệu C

Các script đều tại [sql/benchmark](../../../sql/benchmark/Invoke-ABenchmark.ps1). Không cần SQL Server Agent, không chỉnh schema production, không tự xóa DB hoặc ghi đè evidence. Cần SQL Server 2022 Express và quyền tạo DB test/SHOWPLAN; runner từ chối folder output đã có nội dung.

```powershell
# Từ repository root; chọn một folder mới cho mỗi lần chạy.
pwsh -NoProfile -File sql/benchmark/Invoke-ABenchmark.ps1 `
 -Server ".\SQLEXPRESS" -DataMode Mock `
 -OutputDirectory "<new-output-directory>"
pwsh -NoProfile -File sql/benchmark/Test-ABenchmark.ps1 `
 -EvidenceDirectory "<same-output-directory>"
# Cài vào venv riêng nếu cần; không thêm thư viện vào ứng dụng.
python -m pip install -r sql/benchmark/requirements.txt
python sql/benchmark/render_results.py "<same-output-directory>"
```

Mock runner tạo mới DB FitLife_A59_Bench_* để tương thích guard generator #59. Hai DB đã đo: `FitLife_A59_Bench_Realistic_8c85bd7f` và `FitLife_A59_Bench_Large_576da33c`. Chạy lại mặc định tạo DB khác, không xóa hoặc dùng lại các DB này. Seed và ReferenceDate có thể đổi bằng tham số; fixture vẫn phải có ≥70.000 lịch và đủ slot, nếu không sẽ từ chối thay vì sinh lịch chồng. Bộ tham số đã đo là mặc định trong bảng môi trường, không hứa mọi tổ hợp cấu hình đều đạt benchmark giống nhau.

Khi C bàn giao, owner C cung cấp DDL, generator/dataset và commit nguồn qua #61; nhóm chuẩn bị **bản sao DB test** FitLife_A63_Bench_* có đầy đủ A và C/B phụ thuộc, giữ nguyên index C để so A/B, không phải trỏ runner vào DB dự án. Đối chiếu sáu cột đọc/tên/kiểu, PK/FK trusted, MaGHV và FK tới gói, số dòng ≥70.000, trạng thái, phân bố PT/ngày/CN và LSCT tại ngày tập. Nếu kiểu physical của C khác fixture tinyint/date/time(0), phải review contract trước, không tự sửa C để chạy được.

Manifest JSON do owner bàn giao, không dùng ví dụ này như bằng chứng nguồn thật:

```json
{
  "Repository": "nhaajtdajt/fitlife-hub-csdlnc",
  "Issue": 61,
  "SourceCommit": "<40-character-real-source-commit>",
  "Owner": "<C-owner-confirmation>",
  "Dataset": "Large",
  "SourceDescription": "<DDL/generator/version and test snapshot provenance>"
}
```

```powershell
pwsh -NoProfile -File sql/benchmark/Invoke-ABenchmark.ps1 `
 -DataMode C -PreparedCDatabase "FitLife_A63_Bench_<snapshot>" `
 -ConfirmIsolatedC -CProvenancePath "<handoff.json>" `
 -ReferenceDate "<matching-A-reference-date>" -MaNV <selected-active-PT> `
 -OutputDirectory "<new-C-evidence-directory>"
```

Mode C không seed/ghi đè bảng hoặc sửa procedure: yêu cầu report đúng bản main đã duyệt, full C schema có MaGHV/FK, contract/integrity đạt và candidate chưa có. Chỉ cập nhật statistics, thử index A và rollback probe trong DB test đã xác nhận. Manifest là khai báo nguồn cần owner kiểm chứng, không tự chứng minh dữ liệu thật chỉ vì chạy được mode C. Runner mặc định chọn PT mã nhỏ nhất (MaNV=0), có thể chọn bằng `-MaNV`; snapshot C cần có PT còn giai đoạn mở tại ngày tham chiếu, chuyển trong tháng và lịch cả hai phía. Thống nhất tham số trước lần đo, không sửa ngầm dữ liệu chính thức. Giữ nguyên A/B trong cùng snapshot và ghi lại toàn bộ index C, trạng thái, tham số, nguồn và plan.

## 9. Kiểm thử, acceptance và phần còn chờ

| Nội dung | Kết quả / bằng chứng |
|---|---|
| Chạy SQL trên DB riêng, có/không ứng viên, Realistic/Large | DONE trên mock C; 200 mẫu đo, 20 nhóm so sánh, 10 mẫu mỗi nhóm |
| Output và dữ liệu bất biến | **214 PASS, 0 FAIL** trong harness: 200 so sánh output, validation đầu vào và snapshot cả năm bảng/transaction; warm-up/plan equality cũng được kiểm tra để dừng nếu sai |
| Hậu kiểm và guard | **37 PASS, 0 FAIL** tại [validation.json](img/a63-mock-20261222/validation.json): số lần lặp, UQ giữ nguyên/candidate gỡ, plan đủ, PT hai CN, fixture sai CN bị từ chối 56308 rồi rollback, không ghi đè evidence, mode C từ chối DB dự án/thiếu provenance trước SQL |
| STATISTICS IO/TIME, actual XML, ảnh và giải thích | DONE trên mock: 200 log, 64 XML, 25 PNG, bảng trước/sau và trade-off |
| Benchmark chính thức với C thật ≥70.000 dòng | **BLOCKED** — chưa có bàn giao #45/#61; không có số đo C thật trong tài liệu này |
| Tích hợp C/B, quyền/NT24, race ứng dụng | Chưa nghiệm thu; mock không có luồng gói/trừ buổi hoặc quyền thực tế |
| Quyết định deploy index | Chờ owner review kết quả mock và đo lại trên C thật; không tự đổi script index production |
| PR và issue | PR chỉ Refs #63; không merge, không đóng #63/#80; không sửa PR #93/#94 |

Lần chạy harness đầu tiên bị dừng khi adapter đặt tên bảng khác do actual-plan result set xen giữa output báo cáo. Đã chuẩn hóa **tên bảng adapter**, không đổi cột/dòng hoặc bỏ bớt output để so bằng; bộ đầy đủ chạy lại sau sửa mới là bằng chứng công bố. Artefact lần chưa hoàn tất chỉ ở TEMP, không được dùng trong bảng kết quả.

Các bước tiếp theo: C bàn giao nguồn và snapshot; owner A/C xác nhận contract/phân bố và chọn PT/tháng đại diện; chạy mode C trên DB riêng, review plan parameter reuse/sort-spill và cân đối chi phí ghi; sau đó mới quyết định index và cập nhật nghiệm thu/báo cáo trong task được giao. Không nhận kết quả mock như PASS toàn Issue #63.

Nguồn nền tảng: [STATISTICS TIME](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-statistics-time-transact-sql), [STATISTICS XML](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-statistics-xml-transact-sql), [included columns](https://learn.microsoft.com/en-us/sql/relational-databases/indexes/create-indexes-with-included-columns). Các nguồn mô tả cơ chế SQL Server; toàn bộ số liệu FitLife trong báo cáo đến từ lần chạy đã lưu, không từ ví dụ tài liệu.
