# Module A — Nghiệm thu tổng thể theo Issue #80

## 1. Phạm vi, phiên bản và cách đọc kết quả

Ngày đối chiếu: **22/12/2026**, giờ nghiệp vụ Asia/Ho_Chi_Minh. Phạm vi gồm [đề bài](../../../de.md), [phân công/hợp đồng](../../phan-cong.md), [quyết định nhóm](../../quyet-dinh.md), [GĐ1 A](../../gd1/a/README.md), [logic tổng](../../gd1/thiet-ke-tong.md), toàn bộ tài liệu GĐ2 A và các script A. Nghiệm thu theo [#80](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/80) rộng hơn phạm vi ba procedure đã triển khai ở #55; kết quả chức năng của #55 không thay kết luận hoàn tất #80.

| Nguồn | Phiên bản và trạng thái đã kiểm tra |
|---|---|
| main | `49c8d8ee55152f4b74351b3bc9ab0e8940fc4298`; PR #86–#90 và #92 đã merge, bao gồm sửa lỗi `8b731cf` |
| PR #91 | CLOSED, không merge; đóng ngày 22/12/2026 vì PR #93 thay thế và kế thừa nội dung `e13c484` |
| PR #92 | MERGED lúc 15:00:39 UTC+07 ngày 22/12/2026 bằng merge commit `49c8d8e`; head dữ liệu `d52cb6c` |
| Nhánh nghiệm thu / PR #93 | `a/gd2-module-a-acceptance` đã merge origin/main sau #92; PR #93 vẫn OPEN/Draft, chỉ có diff tài liệu so với main |
| C/B | Chưa có PR GĐ2 phù hợp trong danh sách PR đã fetch; #57/#61 và #56 còn OPEN, chưa có bình luận bàn giao |

PR #87–#89 trước đây merge vào nhánh trung gian; PR #90 đã đưa các thay đổi này vào main. PR #92 đã thực sự merge qua GitHub sau khi kiểm tra quyền WRITE, merge commit được phép, trạng thái CLEAN/MERGEABLE, main protected=false và không có branch rules áp dụng; không dùng admin hoặc bypass. Ba file #59 hiện có trên main. PR #91 đã đóng với [ghi chú PR #93 kế thừa và thay thế](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/pull/91#issuecomment-7942394736). Không merge PR #93 hoặc đóng #71/#80 trong lần cập nhật này.

Quy ước trạng thái:

- **PASS:** có bằng chứng thực thi hoặc đối chiếu tĩnh trực tiếp cho đúng phạm vi ghi ở hàng đó. Bằng chứng tĩnh không được diễn giải thành kiểm thử runtime.
- **FAIL:** yêu cầu hiện chưa được đáp ứng trong sản phẩm kiểm tra; có thể là chức năng thiếu, không nhất thiết là regression của code #55.
- **BLOCKED:** chưa thể hoàn tất do phụ thuộc đầu vào, review hoặc tích hợp cụ thể.
- **NOT VERIFIED:** chưa có bằng chứng thực nghiệm/triển khai cho kết luận tương ứng.

## 2. Nguồn bằng chứng và lần thực thi mới

| Mã | Bằng chứng | Phạm vi |
|---|---|---|
| E01 | [DDL](../../../sql/01_tables_a.sql), [từ điển vật lý](thiet-ke-vat-ly.md), [test DDL](../../../sql/tests/01_tables_a.test.sql) | 4 bảng, 23 cột, 4 PK, 2 UNIQUE, 4 FK, 7 CHECK, 0 DEFAULT; PK INT IDENTITY, tiền BIGINT |
| E02 | [Báo cáo hoa hồng](../../../sql/02_procs_a.sql), [điều chuyển/đồng bộ](../../../sql/03_write_procs_a.sql) | OUTER APPLY, bảng tạm, SERIALIZABLE, transaction, guard và application lock |
| E03 | [Index](../../../sql/04_indexes_a.sql), [role](../../../sql/05_permissions_a.sql) | Index ứng viên; quyền EXEC và DENY DML opt-in |
| E04 | [Kịch bản](kich-ban.md), [ma trận](ma-tran-tham-chieu.md), [baseline](phan-tich-truy-van.md) | KB-A1/A2/A3, tần suất và mẫu SQL đã chốt |
| E05 | [Test #55](../../../sql/tests/02_solutions_a.test.ps1), [kết quả lần trước](ket-qua-kiem-thu-55.md), phụ lục A của tài liệu này | 69 ca gồm 29 baseline; phụ lục là kết quả chạy mới |
| E06 | [Protocol](protocol-a-c.md), [PowerShell](../../../sql/ops/Invoke-AChiNhanhSync.ps1), [Task template](../../../sql/ops/AChiNhanhSync.task.template.xml), [vận hành](van-hanh-dong-bo.md) | Tài liệu bàn giao và cơ chế vận hành; không phải chứng nhận task đã cài |
| E07 | [PR #92 tại commit dữ liệu](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/tree/d52cb6ceae1f99e4b47d89b2d2a498bf63bad38c), phụ lục B | Generator và validation lấy từ đúng commit; ba file đã có trên main qua merge `49c8d8e`, blob Git giữ nguyên |
| E08 | [Báo cáo](../../bao-cao/a.md), bảng trạng thái PR/issue tại mục 1 và 8 | Tổng hợp học thuật, phụ thuộc và nội dung chưa nghiệm thu |

### 2.1. Preflight và cách chạy

SQL Server **2022 Express 16.0.1000.6**, instance `.\SQLEXPRESS`. Trước chạy: available physical memory 4.418.932 KiB, `process_physical_memory_low=0`; semaphore pool 1 có 2.518.488 KiB khả dụng, không có waiter; ổ D còn 126.961.745.920 byte. Đây là kiểm tra tài nguyên để quyết định chạy chức năng, không phải số liệu hiệu năng truy vấn.

Chỉ chạy một lượt sinh hai dataset, mỗi bộ hai bản để đối chiếu tái lập; không thử Large liên tục. Không thay cấu hình server, không tắt constraint khi sinh, không ghi vào CSDL dự án. Tại lúc chạy nghiệm thu trước khi merge #92, nguồn #59 được lấy từ Git vào thư mục tạm riêng; DDL lấy từ main. Hiện #92 đã merge; đối chiếu blob xác nhận cùng nguồn đã kiểm thử, không chạy lại SQL trong lần cập nhật trạng thái này. Các fixture sai chỉ dùng trong DB kiểm thử và rollback. Bộ #55 có reset fixture trong DB mới do chính harness tạo.

| Nhóm kiểm tra mới | CSDL / nguồn log local | Expected | Actual | Trạng thái |
|---|---|---|---|---|
| DDL/metadata | `FitLife_A80_DDL_2297152b`; `%TEMP%/fitlife-a80-ddl-results.json` | Đúng metadata, dữ liệu hợp lệ, 25 ca từ chối và cleanup | 25; PASS DDL/metadata/valid cases/overlap limitation/rollback cleanup | PASS |
| #55 + baseline | `FitLife_A55_Test_14e7b352`; `%TEMP%/fitlife-a55-results.json` | 69 PASS, 0 FAIL | 69 PASS, 0 FAIL | PASS trong phạm vi mock |
| #59 | Bốn DB ở mục 4; `%TEMP%/fitlife-a80-seed-results.json` | 21 PASS, 0 FAIL | 21 PASS, 0 FAIL | PASS chức năng dữ liệu A |

Test DDL gốc có `USE tempdb` và SQLCMD include. Harness nghiệm thu chỉ đổi đích USE sang DB mới, mở rộng `:r sql/01_tables_a.sql`, rồi chạy các batch GO trên cùng connection; không sửa test/DDL trong repository. Bộ #55 chạy nguyên script repository. Bộ #59 chạy các ca của harness đã có và bốn validation sạch cuối cùng riêng trên đúng bốn DB vừa sinh; phụ lục B ghi đủ 21 expected/actual. Log cũ #55 được sao lưu trước khi chạy; log gốc #59 và log timeout trước không bị ghi đè.

Không cộng 29 baseline với 69 test #55 thành 98 ca độc lập. 25 là số ca từ chối DDL đúng kỳ vọng, không phải tổng số assertion metadata. Không cộng các số trên thành một con số khẳng định mức bao phủ toàn hệ thống.

## 3. Bảng nghiệm thu thiết kế, cài đặt và tích hợp

| ID | Yêu cầu | Bằng chứng | Trạng thái | Blocker |
|---|---|---|---|---|
| NT01 | Giữ bốn quan hệ và thuộc tính logic GĐ1 | E01; test metadata mới đối chiếu đủ 23 cột | PASS | — |
| NT02 | PK/FK/UNIQUE/CHECK, IDENTITY và thứ tự tạo bảng | E01; DDL mới chạy thành công, 25 ca lỗi đúng kỳ vọng | PASS | — |
| NT03 | NULL chỉ tại MaCNHienTai và hai ngày kết thúc; FK NO ACTION/NO ACTION | E01; metadata và ca xóa cha có con | PASS | — |
| NT04 | Tiền BIGINT NOT NULL >=0, mã INT đồng nhất trong A | E01; test biên tiền, so định nghĩa cột | PASS | — |
| NT05 | Khóa, PTH, BCNF và MaCNHienTai dư giữa quan hệ đúng GĐ1 | E01, logic tổng và mục 3 báo cáo; đối chiếu tĩnh | PASS | Không suy ra cache tự nhất quán |
| NT06 | Ba kịch bản, ma trận I/R/U/D và tần suất giữ nguyên | E04; đối chiếu tĩnh 24/tháng, ngân sách 10/tháng, 120/ngày và job riêng | PASS | — |
| NT07 | Điều chuyển D+1; cache giữ CN cũ trong D | E02, E05: SP transfer và baseline transfer | PASS | Phạm vi API PT hiện có |
| NT08 | Từ chối giai đoạn hiện tại đã hẹn kết thúc D hoặc D+7 | E05: hai ca lỗi 51205, dữ liệu không đổi, tx=0/0 | PASS | — |
| NT09 | Chặn thay đổi chờ và lịch Đã đặt vướng từ D+1 | E02, E05: pending guard, recheck committed booking 51208 | PASS | Mock lịch C |
| NT10 | Dữ liệu chuyển hợp lệ tạo hai khoảng liền kề; kiểm tra khoảng chồng | E02: guard 51206; E05 chuyển D/D+1; E07 validation không chồng | PASS | Không mở rộng kết luận sang mọi writer |
| NT11 | Chỉ lịch trạng thái 2, xác định CN/mức tại NgayTap, không nhân dòng do JOIN | E02, E05: 5 buổi = 620.000; thiếu/chồng vẫn giữ 5 dòng, lịch hủy không tính | PASS | Một dòng/MaLH nguồn; không dùng cache lịch sử |
| NT12 | Ngăn hai MaLH khác nhau đại diện cùng PT/ngày/giờ chưa hủy | Mock C không có UNIQUE nghiệp vụ; A không tự gộp hai lịch khác mã | NOT VERIFIED | C phải bảo vệ tính duy nhất; chưa có DDL/đường ghi C thật |
| NT13 | Thiếu/chồng/sai CN làm báo cáo chưa đầy đủ; subtotal chỉ là một phần | E05: thiếu mức còn 320.000, 2 bất thường; all-abnormal tiền NULL | PASS | — |
| NT14 | Header/nhóm/chi tiết cùng tập dữ liệu khi có writer | E02; E05: concurrent rate commit, header=detail=640.000 | PASS | Không đồng nghĩa snapshot tại một wall-clock tuyệt đối |
| NT15 | UPDATE + INSERT điều chuyển rollback toàn bộ khi lỗi | E05: SP rollback 547 và ca baseline rollback | PASS | — |
| NT16 | App lock cùng PT/khác PT, timeout, release COMMIT/ROLLBACK | E05: 51201, rc=-1, khác PT rc>=0, release rc=1 | PASS | Chỉ phạm vi application lock đã thử |
| NT17 | Protocol chung đầy đủ resource/database/principal/thứ tự | E02, E06; đối chiếu tĩnh với skeleton bàn giao | PASS | Không phải C đã áp dụng |
| NT18 | Race điều chuyển/đặt lịch qua API C thật, cả hai thứ tự commit | Chỉ mock và session tuân protocol trong E05 | BLOCKED | Owner C triển khai protocol, bàn giao schema/API và test tích hợp |
| NT19 | Đồng bộ NULL đúng, chỉ ghi khác và chạy lại an toàn | E05: sync 2 rồi 0; danh sách hai cách tương đương | PASS | Dùng ngày server; không tự chạy trên snapshot ngày khác |
| NT20 | Đồng bộ phát hiện nhiều khoảng hiệu lực | E02, E05: lỗi 51302; kiểm tra trước UPDATE | PASS | — |
| NT21 | Tái dùng UNIQUE index, index ứng viên không INCLUDE MaNV dư | E03, E05: clusteredPK=1, explicit include=0; equivalence trước/sau | PASS | Không xác nhận optimizer đã dùng index |
| NT22 | Index/bảng tạm thực sự cải thiện IO/CPU/elapsed | Chưa đo actual plan hoặc STATISTICS | NOT VERIFIED | Chuyển #63, không suy từ số test PASS |
| NT23 | Role opt-in, EXEC đúng vai trò, DENY DML, ownership chaining | E03, E05: user thử nghiệm, lỗi quyền 229 và EXEC thành công | PASS | Không gán tài khoản thật |
| NT24 | Giới hạn quản lý chỉ xem CN mình qua caller | Procedure nhận bộ lọc nhưng chưa có caller/danh tính được triển khai trên main | FAIL | Thành viên phụ trách Web triển khai auth/caller theo CN; SQL bàn giao hợp đồng; chi tiết trách nhiệm và exit criteria tại mục 5 |
| NT25 | PowerShell log/số dòng/lỗi, 3 retry ×60s, lỗi dữ liệu không retry | E06, E05: 4 call/3 delay giả lập, 51302 dừng, success log SQL thật | PASS | Retry/delay dùng injection; kết nối harness không nghiệm thu TLS |
| NT26 | Task 00:00 +07, boot/missed-run, TLS/account/ACL/cảnh báo thực tế | Template/hướng dẫn có; chưa cài task hoặc kiểm tra account thực | NOT VERIFIED | Owner cấu hình và nghiệm thu môi trường; không tự cài |
| NT27 | Số dòng Realistic/Large đúng đề nghị | E07, lần thực thi mới mục 4 | PASS | Review phân bố vẫn chờ owner |
| NT28 | Toàn vẹn, không chồng, R07 và mức bao phủ trong dataset A | E07: validation trên cả hai bộ và bản sao; DBCC, constraint enabled/trusted | PASS | Không phải constraint chống chồng toàn hệ thống |
| NT29 | Tái lập cùng seed/ngày, khác seed bị nhận diện | E07: EXCEPT hai chiều và lỗi mismatch 51935 | PASS | Theo phiên bản generator hiện tại |
| NT30 | Đích xác nhận, từ chối DB có dữ liệu, không ghi đè | E07: 51901/51905; số dòng trước/sau giữ nguyên | PASS | Chỉ chạy DB test prefix đã xác nhận |
| NT31 | Dữ liệu lịch C thật >=70.000 dòng, đúng hợp đồng và gói | Main không có DDL/seed C; #61 còn OPEN, chưa có bằng chứng bàn giao | BLOCKED | C cần B cung cấp gói và dữ liệu hợp lệ |
| NT32 | Benchmark trước/sau, logical reads/CPU/elapsed/actual plan | Mục 6 mới chuẩn bị, chưa thực nghiệm | BLOCKED | NT31 và lịch đo/tài nguyên; ảnh/plan vẫn TODO |
| NT33 | Báo cáo 9 phần, truy xuất số liệu và phụ thuộc PR | E08 và kiểm tra đường dẫn; giữ TODO hiệu năng | PASS | Bản thảo, chưa nghiệm thu toàn bộ #71 |
| NT34 | Đánh giá cá nhân do Hậu xác nhận | Mục 9 báo cáo giữ TODO, không chấm điểm/nhận xét thay owner | NOT VERIFIED | Hậu trực tiếp xác nhận |
| NT35 | Đủ thủ tục quản trị yêu cầu #80 ngoài ba procedure #55 | Main vẫn chỉ có ba SP gốc; [Draft PR #94](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/pull/94), commit `3d18c3e`, bổ sung quản trị/lịch sử lương và mức; NT35 53 PASS (20 cũ + 33 mới), regression #55 69 PASS, #59 21 PASS, DDL 25 ca từ chối đúng kỳ vọng | FAIL | #94 chưa merge; NT24 production/service initializer/facade legacy, tích hợp C và phạm vi non-PT/mức đầu CN mới còn chờ; chưa đủ nghiệm thu toàn tiêu chí |
| NT36 | Mọi đường ghi bảo vệ R08/R09, chức vụ bất biến và lịch sử không hồi tố/xóa | DENY bảo vệ hai role; chưa có API hợp lệ đầy đủ, admin vẫn bypass được | FAIL | Owner SQL chốt writer/quyền; owner C bảo vệ đường ghi lịch; Web chỉ gọi SP theo hợp đồng, không DML tùy ý; chưa có bằng chứng hoàn tất |
| NT37 | Khung Express/React và màn hình #67/#80 | Không có app/ trên main, không có PR web trong danh sách hiện có | FAIL | Implementation thuộc thành viên phụ trách Web; nhóm cần xác nhận tên người, không assign implementation Web cho Hậu |
| NT38 | A review PR Module B theo #55 | Không có PR GĐ2 B phù hợp; #56 còn OPEN | BLOCKED | B mở PR để A review nội dung, không approve thay |
| NT39 | Ghép ứng dụng và chạy chuỗi kịch bản #78 | #78 OPEN; chưa có app và bằng chứng kiểm thử xuyên module | BLOCKED | A/B/C/D phối hợp |
| NT40 | Review và merge deliverable #59/#71 | #59 đã merge qua PR #92; #91 đóng và được #93 kế thừa; #93 còn Draft | BLOCKED | Phần dữ liệu đã merge không thay nghiệm thu toàn báo cáo: #93 cần review, #63 và đánh giá cá nhân còn thiếu; không merge #93 |
| NT41 | Tương thích kiểu mã/tiền với nguồn D hiện có | origin/d/gd2-module-d: MaCN/MaNV INT; DonGia/GiamGia/TongTien BIGINT | PASS | Đối chiếu tĩnh branch D, chưa chứng minh tích hợp D/B/C thật |

**Bổ sung bằng chứng NT35 (22/12/2026):** [PR #94](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/pull/94) giữ nguyên phần 20 test ban đầu, bổ sung lịch sử lương, conversion idempotent/rollback, một lịch lương tương lai/NV, hủy giữ audit, đồng bộ only-changed và mức hoa hồng tương lai. 53 PASS/0 FAIL tại DB `FitLife_A35_Test_75b6a90b`; hai session Admin kiểm tra lại sau lấy khóa, timeout/rollback không để lại ghi dở. [Expected/actual và thiết kế tại commit NT35](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/blob/3d18c3ed733fe081de8ecb33437c85b903a253c7/docs/gd2/a/quan-tri-nt35.md). Đây là code còn ở PR riêng, chưa có trên main; không dùng kết quả mock để tuyên bố đã tích hợp NT24/Web/C thật. Bốn FAIL và toàn bộ trạng thái bảng giữ nguyên; các nhận định inventory ở những hàng khác vẫn mô tả main, không phải source nhánh #94.

Tổng hợp 41 tiêu chí trên: **27 PASS, 4 FAIL, 6 BLOCKED, 4 NOT VERIFIED**. Đây là số tiêu chí nghiệm thu, không phải số test SQL; các FAIL không được bù bằng số PASS.

## 4. Nghiệm thu dữ liệu #59

Nguồn thực thi là hai file SQL tại `d52cb6c`, hiện có trên main sau merge #92 (`49c8d8e`). Nhánh nghiệm thu nhận ba file dữ liệu qua merge main; diff PR #93 không sửa hoặc bổ sung lại các file này. Seed **20261222**, ngày tham chiếu **2026-12-22**. Số dòng thực tế CN/NV/LSCT/HHCN lần lượt **12/700/1.000/24** cho cả hai bản Realistic và **12/70.000/100.000/24** cho cả hai bản Large. Large là stress test, không phải số liệu quy mô sản xuất.

| Dataset/bản | DB kiểm thử mới | Sinh ms | Data allocated MiB | Log allocated MiB | Data used MiB |
|---|---|---:|---:|---:|---:|
| Realistic 1 | FitLife_A59_Realistic1_0ae790ec | 169 | 8 | 8 | 3,5625 |
| Realistic 2 | FitLife_A59_Realistic2_ebf248a2 | 135 | 8 | 8 | 3,5625 |
| Large 1 | FitLife_A59_Large1_f6680eaa | 1.295 | 72 | 72 | 15,5 |
| Large 2 | FitLife_A59_Large2_2970ea4b | 1.201 | 72 | 72 | 15,5 |

Thời gian trên là stopwatch client cho generator, không phải benchmark A1/A2/A3. Dung lượng lấy từ sys.database_files/FILEPROPERTY, gồm overhead và PK/UQ, chưa cài index ứng viên #55 trong DB seed. Không kết luận tốc độ cải thiện từ khác biệt giữa lần sinh gốc và lần nghiệm thu.

Phân bố được validation xác nhận: Realistic PT/lễ tân/bán hàng/quản lý = 520/90/60/30, đang làm/nghỉ = 630/70, NV có 1/2/3 khoảng = 500/100/100, từng chuyển = 200. Large giữ hệ số 100 cho các nhóm này. Lịch sử từ 2025-12-01, các mốc chuyển 16/10 và 16/11/2026, nghỉ hết 30/11; mức mới từ 16/11. Hai biên ngày, BIGINT và R07 giữ nguyên.

Phân biệt ba lần bằng chứng: (1) log gốc 21 PASS; (2) lần trước mở PR #92 timeout khi thiếu memory grant, không có ca hoàn tất; (3) **lượt nghiệm thu này mới đạt lại 21 PASS/0 FAIL** sau preflight đủ bộ nhớ. Nội dung mô tả lịch sử của PR #92/tài liệu seed được viết sau lần (2); phụ lục B ở đây lưu kết quả lần (3). Việc #92 đã merge không thay lịch sử log và không được diễn giải thành tự xác nhận mọi giả định phân bố hay các phần tích hợp đã được review.

## 5. Thiếu sót thực tế và trách nhiệm bàn giao

Sai khác tài liệu cần thống nhất: Issue #80 gọi A1 là điều chuyển, A2 là tính hoa hồng, ngược nhãn KB-A1/KB-A2 trong #47 và #51 đã duyệt. Báo cáo và nghiệm thu giữ **KB-A1 = hoa hồng, KB-A2 = điều chuyển, KB-A3 = danh sách**, đối chiếu theo tên nghiệp vụ; không tự đổi kịch bản. Owner cần xác nhận cách ghi nhãn khi ghép tài liệu.

Không phát hiện regression chức năng trong 69 test #55, DDL và 21 kiểm tra #59 đã chạy. Điều này không chứng minh không còn lỗi ngoài bộ test. Các FAIL NT24/35/36/37 là khoảng trống so với #80 đã xác nhận bằng inventory source, không gọi các chức năng chưa có là đã hoàn thành.

**Phân định phạm vi:** phần Web (Express, React, caller, xác thực/phân quyền ở API và màn hình) thuộc thành viên phụ trách Web; tên người thực hiện cần nhóm xác nhận, không tự bịa người nhận việc. Lần cập nhật này không assign implementation mới cho Hậu, đặc biệt không giao code Web cho Hậu. Vai trò của Hậu ở đây là bàn giao thiết kế/SQL đã có, bằng chứng kiểm thử và phối hợp review hợp đồng. Owner nhóm cần chốt người phụ trách các SP SQL còn thiếu thay vì suy việc thiếu so với #80 thành nhiệm vụ implementation mặc định của Hậu. Không sửa assignee issue trong lượt này.

### 5.1. Trách nhiệm và điều kiện hoàn tất NT24/NT35/NT36/NT37

| Tiêu chí | Trách nhiệm SQL / nghiệm thu | Trách nhiệm Web | Dependency | Exit criteria để xem xét đổi trạng thái |
|---|---|---|---|---|
| NT24 | Bàn giao tham số, output và giới hạn quyền của SP; SQL không tự suy danh tính từ MaCN tùy ý | Thành viên Web lấy danh tính/CN từ session xác thực phía server, kiểm tra phạm vi trước gọi SP; không tin MaCN do client gửi | Nhóm chốt mapping user–role–CN và hợp đồng API | Có PR caller và test cho CN được phép/bị cấm, request đổi CN/NULL không vượt quyền; reviewer kiểm tra bằng chứng |
| NT35 | Owner nhóm phân công người bổ sung SP còn thiếu và chốt chữ ký/transaction/quyền; không gán implementation mới cho Hậu qua tài liệu nghiệm thu | Thành viên Web triển khai Express/API và màn hình gọi SP bằng tham số có kiểu, không thay SP bằng DML tự do | Danh mục SP, hợp đồng, schema A đã duyệt; lịch C cho điều chuyển/nghỉ việc | Đủ các SP còn thiếu có test hợp lệ/lỗi/rollback/D+1/chức vụ cố định, rồi API/màn hình gọi đúng; review riêng từng lớp |
| NT36 | Owner SQL lập inventory writer và role, kiểm tra R08/R09/không hồi tố/xóa; C chịu trách nhiệm writer lịch và protocol | Thành viên Web dùng đường ghi/SP được cấp, không cấp DML rộng cho tài khoản ứng dụng | Chữ ký luồng ghi còn thiếu, quyền kết nối thật và protocol C | Có inventory + permission test + test đồng thời bằng user ứng dụng trên các đường ghi chính thức; không dùng test admin làm bằng chứng bảo vệ user thường |
| NT37 | Bàn giao schema, SP, lỗi lịch vướng/báo cáo và fixture kiểm thử; không triển khai React/Express thay Web | Thành viên phụ trách Web chịu implementation khung và màn hình #67/#80 | Nhóm xác nhận người phụ trách Web, API contract và môi trường kết nối | PR Web được review, chạy màn hình điều chuyển/lịch vướng/hoa hồng và quyền CN; có bằng chứng gọi SQL thật và xử lý lỗi |

### 5.2. Owner, dependency và exit criteria của blocker B/C

Đây là trách nhiệm theo vai trò/module đã có trong phân công, không phải thao tác assign issue hoặc xác nhận đã triển khai. Các trạng thái trong bảng NT giữ nguyên tới khi có bằng chứng mới.

| Blocker / tiêu chí | Owner chịu trách nhiệm | Dependency cụ thể | Exit criteria / bằng chứng cần bàn giao |
|---|---|---|---|
| B1 — NT38, review B cho #55 | Owner B (Trương Nhật Đạt) mở PR; reviewer A/Hậu review nội dung | PR GĐ2 B có diff, hợp đồng và test; #56 hiện OPEN | Link PR B và review thực chất của A, lỗi được xử lý hoặc thống nhất; không approve khi chưa đọc nội dung |
| C1 — NT12/NT31, dữ liệu C cho #63 | Owner C (Ngô Gia An); owner B cung cấp gói/hội viên | Dữ liệu A đã có trên main qua #92; còn DDL C, gói B, seed/config và nguồn dữ liệu C | C bàn giao schema/seed có phiên bản, >=70.000 LICH_HEN_PT hợp lệ, row count + PK/FK/CHECK/unique lịch + phân bố/trạng thái; kiểm tra PT/CN/mức tại NgayTap, không coi mock là C thật |
| C2 — NT18, concurrency A–C | Owner C triển khai đường ghi C; A phối hợp kiểm thử contract | C1 về schema và API C; cùng database/principal/resource/lock order | Log hai session qua đường ghi thật cho cả hai thứ tự đặt lịch–điều chuyển, cùng/khác PT, đổi PT, timeout/rollback/release; không tạo lịch sai CN hoặc công tác chồng |
| BC3 — NT32/#63, benchmark | Người phụ trách thực nghiệm Module A, phối hợp C/B về dữ liệu | C1, snapshot thống nhất, nguồn lực máy và lịch đo riêng; mapping baseline/optimized được review | Thu IO/TIME, actual plan, tham số và lần lặp; đối chiếu kết quả và tổng chi phí SELECT + ghi/đồng bộ/index; chỉ kết luận khi có số đo |
| BC4 — NT39/#78, ghép ứng dụng | Thành viên phụ trách Web/tích hợp và owner B/C/D; không assign Web cho Hậu | PR Web A và màn hình B/C/D, SP/API contract, C2 | Chạy chuỗi kịch bản thật xuyên module, có kết quả và lỗi/rollback/quyền; ghi review vòng tròn |
| R1 — NT40, review báo cáo | Reviewer/repository owner | #92 đã merge; #91 đã đóng; #93 Draft, còn #63 và xác nhận cá nhân | Review bằng chứng của #93 và hoàn tất các phần còn thiếu trước nghiệm thu cuối; user chưa cho merge #93 trong lượt này |

**C:** bàn giao DDL LICH_HEN_PT và dữ liệu có nguồn gốc rõ ràng (không chỉ mock sáu cột), ít nhất 70.000 dòng phục vụ #63; kiểm tra MaNV/MaCN INT, NgayTap DATE, ThoiGianBatDau TIME(0), TrangThai TINYINT 0/1/2 theo hợp đồng. MaGHV/gói, unique chống trùng và các điều kiện giờ/gói thuộc C/B, không tự tạo thay. Xác nhận protocol cùng database FitLife, principal public, resource `FitLife:PT:{MaNV}`, Exclusive/Transaction/5000ms; khóa trước kiểm tra, nhiều PT theo mã tăng dần, giữ tới commit/rollback, mã âm rollback và không ghi. Chạy cả hai thứ tự đặt lịch–điều chuyển qua API C thật, kể cả đổi PT khóa mã cũ/mới; đọc lịch sử theo ngày thay cache.

**B:** cung cấp gói/hội viên cho C và mở PR GĐ2 phù hợp để A review theo vòng tròn. PR #85 thuộc D không thay thế PR B. Chưa có bằng chứng review B nên #55 còn mở. D cần kiểm tra R25 khi tích hợp, không tự coi mã INT/BIGINT tương thích là đã nghiệm thu hóa đơn.

Không tạo trigger chống chồng bao trùm hoặc mở quyền ghi trực tiếp để lấp các API còn thiếu trong lượt này. Giữ nguyên mô hình đã duyệt; nếu đề xuất thay schema cần quyết định owner riêng.

## 6. Chuẩn bị thực nghiệm #63 — chưa thực thi

### 6.1. Điều kiện và nguồn baseline/optimized

Chưa có bằng chứng dữ liệu/implementation C thật sẵn sàng trong repository hoặc bàn giao ở #61/#57. Không lấy các DB FitLife_A51/A55 mock làm dữ liệu chính thức. Do đó chưa chạy benchmark, chưa bật STATISTICS IO/TIME để ghi kết quả và chưa thu actual execution plan A. [Vị trí lưu minh chứng](img/README.md) được chuẩn bị nhưng chưa có ảnh/plan hiệu năng A.

Đã kiểm tra cú pháp PowerShell của mẫu và thực thi phần tạo file ở thư mục tạm mới: sinh được `a1-baseline.sql` và `a1-optimized.sql`; không kết nối SQL và chưa xác minh thực thi hai script trên C thật.

Mẫu dưới chuẩn bị hai script trong một thư mục đầu ra **mới**. Chỉ trích các SQL baseline #51 và lệnh gọi procedure #55; không kết nối hay thực thi SQL, không tạo index. Cần chọn cùng DB snapshot đã nghiệm thu và tham số tháng/CN/PT phù hợp dữ liệu C, thu mọi output; baseline và optimized có cách bố trí output khác nên đối chiếu theo MaLH, tiền, nhóm và hai trạng thái nghiệp vụ trước khi đo. Không chỉ so dòng đầu hoặc tổng tiền.

```powershell
# Chạy từ repo root; chỉ tạo file chuẩn bị, chưa đo.
$output = Join-Path $env:TEMP ('fitlife-a63-prepared-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $output | Out-Null
$doc = Get-Content -Raw -Encoding utf8 docs/gd2/a/phan-tich-truy-van.md
$fence = ([string][char]96)*3
$pattern = '(?s)'+$fence+'sql\s*\r?\n(.*?)\r?\n'+$fence
$blocks = @([regex]::Matches($doc,$pattern) | ForEach-Object {$_.Groups[1].Value})
if ($blocks.Count -ne 15) { throw 'Baseline changed; review extraction first.' }
# NULL intentionally forces selection of a real test period instead of guessing.
$parameters = @'
SET NOCOUNT ON; SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
DECLARE @Nam INT=NULL, @Thang INT=NULL, @MaNV INT=NULL, @MaCN INT=NULL;
IF @Nam IS NULL OR @Thang IS NULL THROW 51600,N'Choose reviewed period first.',1;
DECLARE @TuNgay DATE=DATEFROMPARTS(@Nam,@Thang,1), @DenNgay DATE;
SET @DenNgay=DATEADD(month,1,@TuNgay);
'@
$baseline = $parameters + @'

BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @ThoiDiem DATETIME2(0)=CONVERT(DATETIME2(0),SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
 SET STATISTICS IO ON; SET STATISTICS TIME ON;
'@
$baseline += "`n"+$blocks[0]+"`n"+$blocks[1] # detail
$baseline += "`n"+$blocks[0]+"`n"+$blocks[2] # aggregate, repeated CTE
$baseline += "`n"+$blocks[3]                 # pending/provisional
$baseline += @'

 COMMIT;
 SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK;
 SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
 THROW;
END CATCH;
'@
$optimized = $parameters + @'

SET STATISTICS IO ON; SET STATISTICS TIME ON;
BEGIN TRY
 EXEC dbo.a_TinhHoaHong @Nam=@Nam,@Thang=@Thang,@MaNV=@MaNV,@MaCN=@MaCN;
 SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
END TRY
BEGIN CATCH
 SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
 THROW;
END CATCH;
'@
Set-Content -LiteralPath (Join-Path $output 'a1-baseline.sql') -Value $baseline -Encoding utf8
Set-Content -LiteralPath (Join-Path $output 'a1-optimized.sql') -Value $optimized -Encoding utf8
```

Baseline lặp CTE cho chi tiết/tổng hợp và dùng cùng transaction SERIALIZABLE; optimized tái sử dụng #PhanLoai rồi trả output sau commit. Trước đo phải bổ sung đối chiếu CN lọc tồn tại và chuẩn hóa output/header; không coi việc trích file thành công là PASS thực thi hoặc tương đương tích hợp. Cả hai phía giữ các kiểm tra bất thường, không dùng JOIN làm nhân buổi làm baseline. Ghi rõ thời điểm nghiệp vụ nếu kỳ đang mở; trên snapshot tĩnh không tự thay trạng thái lịch giữa hai lần chạy.

A3 dùng Q-A3.1/Q-A3.2 ở [baseline](phan-tich-truy-van.md), cùng CN/ngày và cùng snapshot đã sync. So có/không index ứng viên trên bản sao riêng, không xóa PK/UQ. Q-J/procedure đồng bộ phải đo riêng cả lần có đổi và chạy lại 0 dòng; không tính job vào 120 SELECT/ngày. A2 cần transaction ghi/rollback trên trạng thái được chuẩn bị lại và protocol C thật; không benchmark bằng fixture lỗi hay tự gọi điều chuyển vào snapshot ngày quá khứ.

### 6.2. Kết quả chờ điền và cách thu plan

| Dataset/tham số | Workload | Phương án | Logical reads theo bảng | CPU ms | Elapsed ms | Ghi/log/đồng bộ | Actual plan |
|---|---|---|---|---|---|---|---|
| TODO dữ liệu C/kỳ/PT/CN | A1 | Baseline CTE lặp | TODO #63 | TODO #63 | TODO #63 | TODO temp/khóa | TODO |
| Cùng snapshot | A1 | Procedure + #PhanLoai | TODO #63 | TODO #63 | TODO #63 | TODO tempdb/khóa | TODO |
| TODO CN/ngày | A3 | JOIN lịch sử | TODO #63 | TODO #63 | TODO #63 | Không cache | TODO |
| Cùng snapshot | A3 | Cache không/có index ứng viên | TODO #63 | TODO #63 | TODO #63 | TODO duy trì index | TODO |
| TODO kỳ tải | Q-J | Đồng bộ có đổi/rerun | TODO #63 | TODO #63 | TODO #63 | TODO update/log/retry | TODO |
| TODO tải lịch tương lai | A2 | Điều chuyển, không/có tranh chấp | TODO #63 | TODO #63 | TODO #63 | TODO chờ/rollback | TODO |

Tại thời điểm đo, bật Include Actual Execution Plan trong SSMS, lưu `.sqlplan` và ảnh thật vào thư mục img; ghi phiên bản/schema/index, dataset/seed/ngày, tham số, mức cô lập và thứ tự chạy. Thu Messages của STATISTICS IO/TIME, tách warm-up, owner chốt số lần lặp, dùng thống kê trung tâm và phân tán thay vì chọn lần tốt nhất. Chưa có số liệu nên không viết Scan→Seek, phần trăm giảm hoặc “nhanh hơn”. Không lấy plan của Module D trong PR #85 làm minh chứng A. Tổng đánh giá cache phải gồm SELECT cộng đọc/ghi/khóa/log/scheduler/retry và lưu trữ index, không chỉ một SELECT.

## 7. Hình và giới hạn minh chứng

![ERD GĐ1 đã có trong repository](../../gd1/erd.png)

Nguồn: [ERD GĐ1](../../gd1/erd-tong.md), không phải hình execution plan. Sơ đồ rút gọn A trong báo cáo chỉ diễn giải quan hệ; không thay nguồn logic hoặc chứng minh ràng buộc khoảng đã được DB tự bảo vệ. Chưa tạo ảnh kết quả giả và chưa có screenshot scheduler/TLS/ứng dụng để nghiệm thu.

## 8. Trạng thái issue và việc owner cần xác nhận

| Issue | GitHub | Đánh giá tại lần nghiệm thu | Việc còn lại |
|---|---|---|---|
| #55 | OPEN | Chức năng trong phạm vi đã có: 69 PASS mới, code merge qua #90 | Review B; tích hợp/protocol C thật; không đồng nhất với đủ API #80 |
| #59 | OPEN | 21 PASS tại lần nghiệm thu; code đã vào main qua merge #92 (`49c8d8e`) | Xác nhận phân bố và bàn giao C/B theo exit criteria; merge không tự đóng issue |
| #63 | OPEN | BLOCKED | C bàn giao dữ liệu thật; thực nghiệm IO/TIME/plan và tổng chi phí |
| #67 | OPEN | FAIL về mức sẵn sàng trên main | Thành viên phụ trách Web triển khai khung/màn hình; không assign implementation cho Hậu |
| #71 | OPEN | Bản thảo đủ 9 phần, chưa nghiệm thu cuối | #63, owner xác nhận đánh giá cá nhân và ghép PR |
| #78 | OPEN | BLOCKED | App A/B/C/D và chuỗi kịch bản tích hợp |
| #80 | OPEN | Chưa hoàn tất | Các FAIL/BLOCKED/NOT VERIFIED ở bảng NT; phân công phần còn thiếu |

Hậu cần trực tiếp review/xác nhận: phân bố 90/60/30 ngoài PT, tỷ lệ nghỉ 10% và tính quy luật mẫu; bằng chứng kiểm thử đã kế thừa trong PR #93; hợp đồng SQL–Web và protocol với owner C; điều kiện cài task/account/TLS; đánh giá cá nhân. Owner nhóm chốt người viết các SP còn thiếu và thành viên phụ trách Web; Hậu không được tự gán thêm implementation Web từ bảng nghiệm thu. Không tự xác nhận phần này, không chấm điểm hoặc gán tỷ lệ đóng góp.

## Phụ lục A — Expected/actual mới của bộ #55

| STT | Test | Expected | Actual | Result |
|---|---|---|---|---|
| 1 | A1 transfer and rate change | 5 rows; CN1 200000; CN2 420000; total 620000; 0 abnormal | 5;200000;420000;620000;0 | PASS |
| 2 | A1 ordinary branch | 2 sessions; 200000 | 2;200000 | PASS |
| 3 | A1 missing rate | 5 rows; abnormal 2; partial 320000; incomplete | 5;2;320000;Chưa đầy đủ - kết quả một phần | PASS |
| 4 | A1 overlapping rate | 5 rows; abnormal 1; partial 470000; incomplete | 5;1;470000;Chưa đầy đủ - kết quả một phần | PASS |
| 5 | A1 cross-branch history overlap | 5 rows; abnormal 1; partial 470000; incomplete | 5;1;470000;Chưa đầy đủ - kết quả một phần | PASS |
| 6 | A1 missing history | 5 rows; abnormal 3; partial 200000; incomplete | 5;3;200000;Chưa đầy đủ - kết quả một phần | PASS |
| 7 | A1 wrong branch | 5 rows; abnormal 1; partial 500000; incomplete | 5;1;500000;Chưa đầy đủ - kết quả một phần | PASS |
| 8 | A1 all abnormal | 5 abnormal; money NULL; incomplete | 5;;Chưa đầy đủ - kết quả một phần | PASS |
| 9 | A1 empty report | 0 groups | 0 | PASS |
| 10 | A1 overdue 2026-10-27T17:59:59 | count 0; provisional True | 0;True | PASS |
| 11 | A1 overdue 2026-10-27T18:00:00 | count 1; provisional True | 1;True | PASS |
| 12 | A1 overdue 2026-10-27T18:30:00 | count 1; provisional True | 1;True | PASS |
| 13 | A1 overdue 2026-10-27T19:00:00 | count 1; provisional True | 1;True | PASS |
| 14 | A1 overdue 2026-10-28T00:00:00 | count 1; provisional True | 1;True | PASS |
| 15 | A1 closed month no pending | 0; provisional False | 0;False | PASS |
| 16 | A2 prerequisites | PT; target2; one open interval; zero conflicts | PT;2;1;0 | PASS |
| 17 | A2 successful transfer | old ends15; new starts16 CN2; cache1 | 2026-10-15;2026-10-16;2;1 | PASS |
| 18 | A2 pending transfer | 2 rows; pending | 2;Chờ hiệu lực | PASS |
| 19 | A2 conflict rejects before writes | 507; one open interval | 507;1;1 | PASS |
| 20 | A2 rollback failed insert | error547; one original open interval | True;1;1 | PASS |
| 21 | A2 stale update | error51000 | True | PASS |
| 22 | A3 Oct15 equal | CN1 exists; both 101,102,103 | 1;101,102,103;101,102,103 | PASS |
| 23 | A3 stale cache detected | cache101,102,103; history103 | 101,102,103;103 | PASS |
| 24 | J proposal | 4 rows;101->2;102->NULL | 4;2; | PASS |
| 25 | J sync | 2 updated | 2 | PASS |
| 26 | J rerun | 0 updated | 0 | PASS |
| 27 | A3 after sync CN1 | both 103 | 103;103 | PASS |
| 28 | A3 after sync CN2 | both 101,104 | 101,104;101,104 | PASS |
| 29 | J overlap guard | NV101 count2; error;0 updated | 2;Chồng giai đoạn;0 | PASS |
| 30 | SP report | 620000;5 rows | 620000 | PASS |
| 31 | Index equivalence | identical details;620000 | True;620000 | PASS |
| 32 | SP missing rate | 320000;incomplete;5rows | 320000;True | PASS |
| 33 | SP overlapping rate | 470000;incomplete;5rows | 470000;True | PASS |
| 34 | SP transfer | CN2;D+1;cache1 | 2 | PASS |
| 35 | SP pending guard | 51205 | True | PASS |
| 36 | SP rollback | 547;one original open interval | True;1;1 | PASS |
| 37 | SP sync rerun | 2 then0 | 2;0 | PASS |
| 38 | SP sync overlap | 51302 | True | PASS |
| 39 | Two sessions lock exclusion | 51201 | True | PASS |
| 40 | Recheck committed booking | 51208 | True | PASS |
| 41 | Different PT application locks independent | RC>=0 | 0 | PASS |
| 42 | Same PT application lock blocked | -1 | -1 | PASS |
| 43 | Rollback releases PT lock | 1 | 1 | PASS |
| 44 | Commit releases PT lock | 1 | 1 | PASS |
| 45 | Role report execute ownership chain | 3 result sets | 3 | PASS |
| 46 | Role transfer execute ownership chain | CN2 | 2 | PASS |
| 47 | Role denies INSERT NHAN_VIEN | 229 | True | PASS |
| 48 | Role denies UPDATE NHAN_VIEN | 229 | True | PASS |
| 49 | Role denies DELETE NHAN_VIEN | 229 | True | PASS |
| 50 | Role denies INSERT LICH_SU_CONG_TAC | 229 | True | PASS |
| 51 | Role denies UPDATE LICH_SU_CONG_TAC | 229 | True | PASS |
| 52 | Role denies DELETE LICH_SU_CONG_TAC | 229 | True | PASS |
| 53 | Role denies INSERT HOA_HONG_CHI_NHANH | 229 | True | PASS |
| 54 | Role denies UPDATE HOA_HONG_CHI_NHANH | 229 | True | PASS |
| 55 | Role denies DELETE HOA_HONG_CHI_NHANH | 229 | True | PASS |
| 56 | Role denies INSERT CHI_NHANH | 229 | True | PASS |
| 57 | Role denies UPDATE CHI_NHANH | 229 | True | PASS |
| 58 | Role denies DELETE CHI_NHANH | 229 | True | PASS |
| 59 | Personnel role cannot run service sync | 229 | True | PASS |
| 60 | Sync role ownership chain | one status row | 1 | PASS |
| 61 | Sync role direct write denied | 229 | True | PASS |
| 62 | Clustered PK avoids redundant MaNV include | clusteredPK=1;explicit include=0 | 1;0 | PASS |
| 63 | Report consistent with concurrent rate commit | waited;header=detail=640000 | True;640000;640000 | PASS |
| 64 | Operations SQL success logged | Succeeded with Changed and time | Succeeded;2 | PASS |
| 65 | Operations three retries 60s each (simulated) | 4 calls;3 delays of60 | 4;60,60,60 | PASS |
| 66 | Operations data error not retried | one call;failed;51302 | 1;Failed;51302 | PASS |
| 67 | Operations retry exhaustion fails | 4 calls then failure | 4;True | PASS |
| 68 | Scheduled current end D+0 rejected unchanged | 51205 open-interval error; identical history/employee/bookings; no transaction | True;unchanged=True;tx=0/0 | PASS |
| 69 | Scheduled current end D+7 rejected unchanged | 51205 open-interval error; identical history/employee/bookings; no transaction | True;unchanged=True;tx=0/0 | PASS |

## Phụ lục B — Expected/actual mới của bộ #59

| STT | Test | Expected | Actual | Result |
|---|---|---|---|---|
| 1 | Realistic copy1 counts and validation | 12,700,1000,24;PASS | 12,700,1000,24;PASS | PASS |
| 2 | Realistic copy1 refuses populated DB | 51905;rows unchanged | True;1000/1000 | PASS |
| 3 | Realistic copy2 counts and validation | 12,700,1000,24;PASS | 12,700,1000,24;PASS | PASS |
| 4 | Realistic same seed exact reproduction | all four tables equal both directions | PASS | PASS |
| 5 | Realistic copy2 refuses populated DB | 51905;rows unchanged | True;1000/1000 | PASS |
| 6 | Large copy1 counts and validation | 12,70000,100000,24;PASS | 12,70000,100000,24;PASS | PASS |
| 7 | Large copy1 refuses populated DB | 51905;rows unchanged | True;100000/100000 | PASS |
| 8 | Large copy2 counts and validation | 12,70000,100000,24;PASS | 12,70000,100000,24;PASS | PASS |
| 9 | Large same seed exact reproduction | all four tables equal both directions | PASS | PASS |
| 10 | Large copy2 refuses populated DB | 51905;rows unchanged | True;100000/100000 | PASS |
| 11 | Validation rejects stale cache | 51928 | True | PASS |
| 12 | Validation rejects overlap | 51926 | True | PASS |
| 13 | Validation rejects rate overlap | 51927 | True | PASS |
| 14 | Validation rejects disabled constraints | 51923 | True | PASS |
| 15 | Different seed changes values | CN or salary differs | 6/5;12000000/11500000 | PASS |
| 16 | Reproduction comparison detects different seed | 51935 | True | PASS |
| 17 | Explicit target mismatch rejected | 51901 | True | PASS |
| 18 | Realistic copy1 final clean validation | PASS after fault-fixture rollback | PASS | PASS |
| 19 | Realistic copy2 final clean validation | PASS after fault-fixture rollback | PASS | PASS |
| 20 | Large copy1 final clean validation | PASS after fault-fixture rollback | PASS | PASS |
| 21 | Large copy2 final clean validation | PASS after fault-fixture rollback | PASS | PASS |
