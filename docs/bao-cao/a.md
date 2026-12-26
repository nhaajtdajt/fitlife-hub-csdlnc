# Báo cáo Module A — Chi nhánh, nhân sự và hoa hồng

**Môn học:** CSC12002 — Cơ sở dữ liệu nâng cao. **Đồ án:** FitLife Hub, nhóm 6. **Thành viên phụ trách theo phân công:** Nguyễn Phúc Hậu — MSSV 23120252.

Phần báo cáo tổng hợp tiến trình phân tích, thiết kế, cài đặt và kiểm thử của Module A. Cấu trúc kế thừa các nhóm nội dung nghiệp vụ, tần suất, thiết kế quan niệm và thiết kế logic trong [báo cáo GĐ1 chung](../../bao-cao/BaoCao_GD1_FitLifeHub_Nhom6.docx), đồng thời bổ sung thiết kế vật lý và giải pháp GĐ2. Chưa có mẫu báo cáo GĐ2 chung trong thư mục báo cáo của repository tại thời điểm tổng hợp.

**Mốc cập nhật: 22/12/2026, `main` tại merge commit `49c8d8ee55152f4b74351b3bc9ab0e8940fc4298`.** PR #86–#90 đã merge, nội dung #43/#47/#51/#55 đã có trên `main`, gồm sửa lỗi `8b731cf`. #43, #47, #51 đã đóng; #55 vẫn mở vì còn tiêu chí phối hợp/review. Ba deliverable #59 tại `d52cb6c` đã vào main qua [PR #92](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/pull/92), merge lúc 15:00:39 UTC+07 ngày 22/12/2026. PR #91 đã đóng vì PR #93 thay thế và kế thừa nội dung; PR #93 vẫn Draft. Lượt nghiệm thu #80 trên nhánh từ main kế thừa bản báo cáo `e13c484` của PR #91; kết quả mới và bảng PASS/FAIL/BLOCKED/NOT VERIFIED nằm tại [báo cáo nghiệm thu](../gd2/a/bao-cao-nghiem-thu.md). **Thực nghiệm hiệu năng #63 chưa thực hiện do chờ dữ liệu Module C; các ô TODO ở mục 7 không phải kết quả đo.** Issue #71 chưa đủ điều kiện đóng khi phần đánh giá thực nghiệm còn thiếu.

## 1. Tổng quan Module A

### 1.1. Phạm vi và mục tiêu

Theo [đề bài](../../de.md) và [phân công nhóm](../phan-cong.md), Module A phụ trách bốn quan hệ: CHI_NHANH, NHAN_VIEN, LICH_SU_CONG_TAC và HOA_HONG_CHI_NHANH. Dữ liệu chi nhánh được cung cấp cho các phân hệ hội viên, lịch hẹn và hóa đơn; dữ liệu nhân viên và lịch sử công tác hỗ trợ xác định PT hợp lệ tại ngày tập.

Mục tiêu của thiết kế là bảo toàn thông tin nhân sự theo thời gian, cho phép điều chuyển không làm sai dữ liệu quá khứ, đồng thời phục vụ tra cứu nhân viên hiện tại. Module A đọc lịch PT từ C để tính hoa hồng và kiểm tra lịch vướng, không quản lý gói tập, trừ buổi, check-in hoặc thanh toán thay các module khác.

### 1.2. Vấn đề 5 của đề bài

Một PT có thể chuyển chi nhánh trong tháng. Nếu báo cáo lấy chi nhánh hiện tại của PT để phân bổ tất cả buổi dạy trong tháng, các buổi trước điều chuyển bị quy về chi nhánh mới. Tương tự, lấy mức hoa hồng hiện hành cho buổi quá khứ làm sai kết quả khi chi nhánh đổi mức.

Thiết kế giải quyết hai câu hỏi độc lập theo từng ngày: PT thuộc chi nhánh nào tại NgayTap, và chi nhánh đó áp dụng mức bao nhiêu tại NgayTap. Kết quả phụ thuộc lịch sử công tác và lịch sử mức, không phụ thuộc riêng bản lưu vị trí hiện tại. Việc tra đúng thời gian phải đi cùng phát hiện thiếu/chồng khoảng; bỏ qua dữ liệu lỗi hoặc chọn tùy ý một khoảng không bảo đảm tính đúng đắn.

## 2. Phân tích nghiệp vụ

### 2.1. Yêu cầu và ràng buộc toàn vẹn

Các quy tắc dưới đây tổng hợp từ [quy trình GĐ1 A](../gd1/a/quy-trinh.md), [quyết định nhóm](../quyet-dinh.md) và [ràng buộc logic](../gd1/thiet-ke-tong.md).

| Nội dung | Quy tắc | Phạm vi bảo đảm |
|---|---|---|
| Chi nhánh | Chuỗi có 12 CN; mở trước đóng trong cùng ngày, sức chứa nguyên dương | Miền giờ/sức chứa ở DDL; số CN và cấm xóa là quy tắc quản lý |
| Nhân viên | Chức vụ thuộc PT, Lễ tân, Quản lý chi nhánh, Nhân viên bán hàng; lương không âm | CHECK miền; chức vụ bất biến cần kiểm soát đường ghi |
| Công tác | Khoảng DATE gồm cả ngày đầu/cuối; kết thúc NULL là chưa xác định; không chồng theo NV | CHECK từng khoảng; chống chồng cần kiểm tra liên bộ và transaction |
| Điều chuyển/nghỉ việc | Yêu cầu trong D có hiệu lực D+1; không hồi tố, không thay đổi giữa ngày | QT-A03/QT-A09; API điều chuyển thực hiện kiểm tra trước ghi |
| Mức hoa hồng | Tiền/buổi không âm, khoảng không chồng theo CN; mức mới từ ngày mai | CHECK miền và khoảng; nghiệp vụ quản lý lịch sử mức |
| Lịch PT | PT đúng chức vụ, đúng CN công tác tại ngày tập; điều chuyển không làm lịch Đã đặt từ D+1 mất hợp lệ | R18 và protocol phối hợp A–C |
| Hoa hồng | Mỗi lịch Đã hoàn thành tính một lần; gồm trường hợp hội viên không đến nhưng không hủy đúng hạn | Quyết định #6/#11; trạng thái lịch do C quản lý |
| Dữ liệu quá khứ | Không xóa lịch sử; lịch PT tháng đã qua không sửa/xóa | R21 và kiểm soát quyền/đường ghi; chưa coi mọi truy cập đặc quyền đã bị ngăn |
| Vị trí hiện tại | Sau đồng bộ, MaCNHienTai bằng CN trong giai đoạn bao phủ hôm nay; không có giai đoạn thì NULL | R07, procedure đồng bộ và yêu cầu vận hành |

### 2.2. Quy trình chính

**Tính hoa hồng:** kế toán chọn tháng, có thể lọc CN/PT; quản lý CN chỉ xem phạm vi được phép. Hệ thống lấy lịch hoàn thành, đối chiếu đúng một giai đoạn công tác và đúng một mức tại ngày tập, sau đó cộng tiền từng buổi theo PT/CN. Buổi thiếu mức, sai CN hoặc chồng khoảng nằm trong danh sách bất thường. Có bất thường thì báo cáo **chưa đầy đủ**, số tiền từ buổi hợp lệ là **kết quả một phần**. Trạng thái **tạm tính** độc lập, áp dụng khi kỳ chưa kết thúc hoặc còn lịch Đã đặt đã tới giờ mà C chưa xử lý.

**Điều chuyển PT:** quản lý nhân sự chọn PT và CN đích. Hệ thống kiểm tra giai đoạn hôm nay duy nhất và còn mở, chưa có thay đổi chờ hiệu lực, CN đích khác CN công tác, không có lịch vướng từ D+1. Trong một transaction, giai đoạn cũ kết thúc D và giai đoạn mới bắt đầu D+1. Không tự hủy hoặc chuyển lịch C. Vị trí lưu sẵn không đổi trong D.

**Tra cứu hiện tại:** đọc danh sách theo MaCNHienTai sau đồng bộ; đối chiếu với cách tìm giai đoạn bao phủ hôm nay để kiểm tra tính nhất quán. Người nghỉ vẫn giữ hồ sơ và lịch sử, nhưng không thuộc danh sách CN hiện tại. Job trễ có thể làm bản lưu cũ; nghiệp vụ cần vị trí chính xác theo ngày phải tra lịch sử.

### 2.3. Tần suất và khối lượng

[Bảng tần suất GĐ1](../gd1/a/bang-tan-suat.md) và [kịch bản GĐ2](../gd2/a/kich-ban.md) phân biệt yêu cầu đề với giả định thiết kế. Đề quy định 12 CN, không ấn định số lượt thực hiện ba nghiệp vụ A.

| Workload | Tần suất giả định toàn hệ thống | Cách hiểu |
|---|---|---|
| KB-A1 — xem hoa hồng | 2 lượt/tháng/CN × 12 = 24 lượt/tháng, quy đổi 0,8/ngày | Bao gồm các lượt lọc riêng PT/CN, không tạo định mức bổ sung |
| KB-A2 — điều chuyển PT | Dự trù không quá khoảng 10 lượt/tháng, quy đổi khoảng 0,33/ngày | Là phần PT trong 10 lượt điều chuyển mọi chức vụ; chưa có tỷ lệ PT riêng |
| KB-A3 — danh sách nhân viên | Khoảng 120 lượt/ngày, giả định 12 CN × 10 | Nằm trong 200 lượt tra cứu nhân viên/ngày của GĐ1, không cộng trùng |
| Đồng bộ hiện tại | 1 lần/ngày, riêng với KB-A3 | Retry là lượt vận hành bổ sung, chưa có tần suất retry quan sát |

Quy mô Realistic dự kiến gồm 700 NV, khoảng 520 PT, 1.000 khoảng công tác và 24 khoảng mức. Với giả định 2.700 buổi PT hoàn thành/ngày, tháng quy đổi 30 ngày có khoảng 81.000 buổi hoàn thành; đây không phải số dòng chắc chắn phải quét mỗi báo cáo. Tần suất thấp của báo cáo không đồng nghĩa chi phí mỗi lượt thấp: tra khoảng, phân loại, tổng hợp và sắp xếp có thể xử lý nhiều buổi. Số trang đọc và thời gian cần đo riêng ở #63.

## 3. Thiết kế cơ sở dữ liệu

### 3.1. Thiết kế mức quan niệm

CN và NV liên kết thông qua các giai đoạn công tác. Mỗi NV cần có lịch sử tiếp nhận/công tác; mỗi CN có các mức hoa hồng theo thời gian. Sơ đồ rút gọn dưới đây thể hiện phần A; [ERD tổng](../gd1/erd.png) và [diễn giải ERD](../gd1/erd-tong.md) là căn cứ mô hình nhóm.

```mermaid
erDiagram
    NHAN_VIEN ||--|{ LICH_SU_CONG_TAC : "có lịch sử"
    CHI_NHANH ||--o{ LICH_SU_CONG_TAC : "nơi công tác"
    CHI_NHANH ||--|{ HOA_HONG_CHI_NHANH : "áp dụng mức"
    CHI_NHANH o|--o{ NHAN_VIEN : "vị trí hiện tại lưu sẵn"
```

![ERD tổng GĐ1, nguồn repository](../gd1/erd.png)

Hình là ERD quan niệm nhóm đã lưu, không phải execution plan hoặc kết quả thực nghiệm.

Sơ đồ không biểu diễn đầy đủ ràng buộc khoảng không chồng hoặc sự đồng bộ của thuộc tính suy diễn. Bản số cha có ít nhất một dòng con cũng không tự được bảo đảm chỉ bằng FK từ con tới cha; nghiệp vụ tiếp nhận và khởi tạo mức phải ghi dữ liệu liên quan nguyên tử.

### 3.2. Lược đồ logic, khóa và chuẩn hóa

Theo [lược đồ quan hệ GĐ1](../gd1/luoc-do-logic.png), Module A giữ bốn quan hệ:

| Quan hệ | Thuộc tính | PK và khóa ứng viên khác |
|---|---|---|
| CHI_NHANH | MaCN, TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChua | PK MaCN |
| NHAN_VIEN | MaNV, HoTen, SDT, ChucVu, MaCNHienTai, LuongCoBan | PK MaNV |
| LICH_SU_CONG_TAC | MaLSCT, MaNV, MaCN, NgayBatDau, NgayKetThuc | PK MaLSCT; AK (MaNV, NgayBatDau) |
| HOA_HONG_CHI_NHANH | MaHHCN, MaCN, NgayBatDau, NgayKetThuc, MucHoaHongMoiBuoi | PK MaHHCN; AK (MaCN, NgayBatDau) |

Mã chính xác định các thuộc tính còn lại. Trong hai bảng lịch sử, khóa ứng viên ghép cũng xác định toàn bộ dòng và được ánh xạ sang UNIQUE. Theo tập phụ thuộc hàm GĐ1, bốn quan hệ đạt **BCNF**. UNIQUE ngày bắt đầu chỉ ngăn hai giai đoạn cùng bắt đầu một ngày, không ngăn hai khoảng khác ngày bắt đầu giao nhau.

MaCNHienTai là dữ liệu suy diễn được lưu dư từ quan hệ lịch sử và ngày hiện tại. Có thể gọi đây là lựa chọn phi chuẩn hóa theo nghĩa lưu trữ dư để phục vụ đọc, nhưng **không kết luận NHAN_VIEN vi phạm BCNF**: phụ thuộc tạo dữ liệu dư nằm giữa các quan hệ, không phải phụ thuộc hàm nội bộ giữa các thuộc tính không khóa của NHAN_VIEN. Kết luận toàn lược đồ nhóm đạt 2NF do các quan hệ khác cố ý lưu dư vẫn giữ nguyên; không suy kết luận đó thành mức chuẩn của riêng Module A.

Nếu bỏ MaCNHienTai, mỗi lần xem hiện tại phải xác định giai đoạn theo ngày; nếu giữ, cần cơ chế đồng bộ R07 và giám sát lỗi. Thiết kế chọn giữ theo quyết định nhóm #13. Thuộc tính này chỉ là bản đọc hiện tại, không thay lịch sử khi tính hoa hồng.

### 3.3. Thiết kế vật lý SQL Server

[Từ điển vật lý](../gd2/a/thiet-ke-vat-ly.md) và [DDL A](../../sql/01_tables_a.sql) giữ 23 cột, 4 PK, 2 UNIQUE, 4 FK, 7 CHECK; không khai báo DEFAULT constraint.

| Nhóm thuộc tính | Kiểu/chính sách | Cơ sở lựa chọn |
|---|---|---|
| Bốn mã PK | INT IDENTITY(1,1), NOT NULL | Mã nội bộ tự sinh; không coi mã liên tiếp là quy tắc nghiệp vụ |
| Mã FK | INT | Đồng nhất với PK; chỉ MaCNHienTai được NULL |
| TenCN, HoTen | NVARCHAR(100), NOT NULL | Unicode, giới hạn độ dài phù hợp dữ liệu tên |
| DiaChi | NVARCHAR(255), NOT NULL | Unicode và dung lượng dài hơn tên |
| SDT | VARCHAR(20), NOT NULL | Giữ ký tự và số 0 đầu; không đặt UNIQUE ngoài khóa GĐ1 |
| ChucVu | NVARCHAR(30), NOT NULL, CHECK bốn chức vụ | Giữ danh mục GĐ1; CHECK miền không tự ngăn đổi chức vụ |
| LuongCoBan, MucHoaHongMoiBuoi | BIGINT, NOT NULL, CHECK >= 0 | Nghiệp vụ dùng nguyên đồng Việt Nam |
| Ngày công tác/mức | DATE; bắt đầu NOT NULL, kết thúc NULL được phép | Khoảng gồm hai biên; kết thúc không trước bắt đầu |
| Giờ CN | TIME(0), NOT NULL; mở < đóng | Chính xác đến giây, không hỗ trợ qua đêm |
| SucChua | INT, NOT NULL, CHECK > 0 | Dùng báo cáo lấp đầy, không chặn cổng |

Về tiền, INT dùng 4 byte nhưng miền nhỏ hơn; BIGINT dùng 8 byte và biểu diễn nguyên đồng trực tiếp; DECIMAL(18,0) cũng chính xác và dùng 9 byte. Chênh lệch một byte không phải bằng chứng BIGINT làm workload nhanh hơn. Tổng hợp tiền chuyển biểu thức sang DECIMAL(38,0) để tránh giới hạn SUM(BIGINT), không thay kiểu cột đã duyệt.

Toàn bộ FK dùng ON DELETE NO ACTION và ON UPDATE NO ACTION. Xóa cha đang được tham chiếu bị từ chối, không cascade làm mất lịch sử hoặc tự đặt vị trí nhân viên thành NULL. FK không tự cấm xóa một dòng lịch sử, sửa hồi tố hoặc xóa cha chưa có con; các quy tắc đó cần đường ghi/quyền. Ba cột nullable là NHAN_VIEN.MaCNHienTai và hai NgayKetThuc; không dùng mã 0 hoặc ngày giả làm sentinel.

## 4. Kịch bản và phân tích truy vấn

### 4.1. Ba kịch bản liên kết

| Kịch bản | Input và xử lý | Output / rủi ro chính |
|---|---|---|
| KB-A1 | Tháng, tùy chọn PT/CN; lấy lịch hoàn thành, tra hai loại khoảng tại NgayTap | Nhóm PT/CN, chi tiết và trạng thái; tránh nhân buổi hoặc bỏ buổi lỗi |
| KB-A2 | PT, CN đích; kiểm tra lịch sử/lịch vướng, đóng D và mở D+1 | Kết quả chuyển hoặc danh sách lịch vướng; tránh hai ghi dựa trên điều kiện cũ |
| KB-A3 | CN hôm nay; lọc MaCNHienTai hoặc tra lịch sử ngày hiện tại | Cùng tập NV khi đồng bộ đúng; job trễ tạo chênh lệch cần phát hiện |

Ví dụ trong [#47](../gd2/a/kich-ban.md): PT 101 thuộc CN1 tới 15/10/2026, CN2 từ 16/10. Hai buổi tại CN1 nhận 100.000 đồng/buổi; ba buổi CN2 nhận lần lượt 120.000, 150.000, 150.000 đồng. Tổng hợp là 200.000 + 420.000 = **620.000 đồng**, không phụ thuộc MaCNHienTai tại thời điểm xem. Nếu thiếu mức cho hai buổi 150.000 thì chỉ còn **320.000 đồng một phần**, với hai buổi bất thường; không được gọi là tổng hoa hồng cuối cùng.

### 4.2. Ma trận tham chiếu I/R/U/D

I = INSERT; R = SELECT/đọc điều kiện; U = UPDATE; D = DELETE. X biểu thị tham chiếu trực tiếp. Hai cách A3 là thay thế, không cộng đôi 120 lượt/ngày. Job là workload riêng.

| Quan hệ | A1 I | A1 R | A1 U | A1 D | A2 I | A2 R | A2 U | A2 D | A3 lưu I | A3 lưu R | A3 lưu U | A3 lưu D | A3 lịch sử I | A3 lịch sử R | A3 lịch sử U | A3 lịch sử D | Job I | Job R | Job U | Job D |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CHI_NHANH | — | X | — | — | — | X | — | — | — | X | — | — | — | X | — | — | — | — | — | — |
| NHAN_VIEN | — | X | — | — | — | X | — | — | — | X | — | — | — | X | — | — | — | X | X | — |
| LICH_SU_CONG_TAC | — | X | — | — | X | X | X | — | — | — | — | — | — | X | — | — | — | X | — | — |
| HOA_HONG_CHI_NHANH | — | X | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| LICH_HEN_PT (C) | — | X | — | — | — | X | — | — | — | — | — | — | — | — | — | — | — | — | — | — |

Ma trận chi tiết và ước lượng số bộ trong [phân tích tham chiếu](../gd2/a/ma-tran-tham-chieu.md) không đồng nhất số bộ liên quan với số trang đã đọc. LICH_HEN_PT là tập lớn trong A1; LSCT tuy nhỏ hơn nhưng chịu tranh chấp trong A2; NHAN_VIEN có tần suất đọc cao hơn do A3 nhưng chưa đủ cơ sở kết luận là điểm nghẽn.

### 4.3. Baseline và vấn đề cần xử lý

Baseline gồm 13 mẫu truy vấn/thao tác trong [phân tích truy vấn #51](../gd2/a/phan-tich-truy-van.md). Phép tra công tác cho một ngày có dạng sau; đoạn SQL chỉ minh họa tiêu chí, không phải toàn bộ báo cáo:

```sql
SELECT COUNT_BIG(*) AS SoGiaiDoan, MIN(s.MaCN) AS MaCN
FROM dbo.LICH_SU_CONG_TAC AS s
WHERE s.MaNV = @MaNV
  AND s.NgayBatDau <= @NgayTap
  AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc >= @NgayTap);
```

COUNT kiểm tra số khoảng khớp; MIN chỉ được dùng khi số khoảng bằng 1. Với báo cáo, OUTER APPLY aggregate giữ một dòng cho mỗi lịch nguồn, kể cả khi không tìm được khoảng. Nếu JOIN trực tiếp các khoảng rồi SUM, dữ liệu chồng có thể tạo tích số dòng và tăng tiền sai; DISTINCT hoặc SUM(DISTINCT tiền) cũng không đúng vì nhiều buổi hợp lệ có cùng mức tiền.

Các vấn đề còn lại gồm tái sử dụng kết quả giữa chi tiết/tổng hợp, giữ nhất quán nhiều output, chống phantom lịch đặt mới trong điều chuyển và duy trì bản lưu hiện tại. Những vấn đề này được xử lý ở lớp giải pháp, không sửa mô hình logic để che lỗi dữ liệu.

## 5. Thiết kế và cài đặt giải pháp

### 5.1. Index và đường truy cập

[Script index ứng viên](../../sql/04_indexes_a.sql) không tạo lại UNIQUE(MaNV,NgayBatDau) và UNIQUE(MaCN,NgayBatDau) đã có từ #43. Tiền tố NV/CN hỗ trợ điều kiện bằng, sau đó xét miền ngày bắt đầu; ngày kết thúc/NULL vẫn cần kiểm tra. Không mặc định mọi phép tra sẽ dùng seek hoặc lookup là chi phí chính khi bảng còn nhỏ.

Ứng viên bổ sung trên NHAN_VIEN có key MaCNHienTai, INCLUDE HoTen/SDT/ChucVu, filter MaCNHienTai IS NOT NULL. MaNV là clustered PK đã có trong leaf nên không INCLUDE dư. Index có thể bao phủ output Q-A3.1 nhưng thêm bản sao dữ liệu và chi phí ghi/log khi đổi CN, nghỉ việc hoặc sửa cột INCLUDE. Kết quả chức năng trước/sau tương đương không chứng minh truy vấn đã dùng index hoặc chạy nhanh hơn.

Chưa tạo index phủ riêng cho LSCT/HHCN vì sẽ trùng phần lớn đường truy cập UNIQUE trong khi mẫu Realistic nhỏ. Index theo NV/ngày/trạng thái trên lịch C chỉ là đề xuất cần chủ bảng C phối hợp. Không partition các bảng A ở giai đoạn này: chưa có workload lưu trữ/xóa theo kỳ đủ căn cứ bù độ phức tạp; partition log C nằm ngoài quyền sở hữu A.

### 5.2. Procedure báo cáo hoa hồng

[dbo.a_TinhHoaHong](../../sql/02_procs_a.sql) nhận năm/tháng và bộ lọc PT/CN. Trong transaction SERIALIZABLE, procedure phân loại mỗi buổi bằng baseline OUTER APPLY, ghi kết quả vào #PhanLoai và đếm lịch Đã đặt đã tới giờ. Sau commit, header, nhóm PT/CN và chi tiết chỉ đọc tập tạm và scalar đã chụp, không đọc lại nguồn riêng cho từng output.

Lựa chọn temporary table có mục tiêu tái sử dụng và giữ các output cùng dữ liệu. Đánh đổi gồm cấp phát/ghi/đọc tempdb và chi phí giữ khóa nguồn dưới SERIALIZABLE; chưa có số đo để kết luận ưu thế so với lặp CTE. Phương án SNAPSHOT cần cấu hình và đánh giá version store ở mức nhóm, nên chưa được tự bật. Thời điểm báo cáo không phải cam kết snapshot wall-clock tuyệt đối nếu phải chờ khóa trước khi đọc.

ChuaDayDu và TamTinh là hai cờ độc lập. Nếu tất cả buổi bất thường, tổng hợp tiền hợp lệ là NULL; nếu không có lịch, danh sách rỗng. Theo QT-C7, quyết định #2/#11 và R20, lịch phải được hoàn thành khi tới **giờ bắt đầu**, không đợi hết buổi; vì vậy lịch 18:00 còn Đã đặt được xét từ đúng 18:00. Procedure A chỉ ghi nhận trạng thái chờ, không tự chuyển trạng thái hoặc trừ buổi thay C.

### 5.3. Transaction điều chuyển và ràng buộc giai đoạn mở

[dbo.a_DieuChuyenPT](../../sql/03_write_procs_a.sql) kiểm tra đúng một giai đoạn bao phủ D rồi lấy giai đoạn bằng cùng điều kiện hai biên. Giai đoạn đó phải có NgayKetThuc NULL; đã hẹn kết thúc trong D hoặc tương lai thì trả lỗi nghiệp vụ 51205 trước UPDATE. Điều kiện này bảo vệ yêu cầu nghỉ/điều chuyển đã hẹn theo QT-A03/QT-A09, không đổi chính sách D+1.

Sau kiểm tra PT, CN đích, khoảng chồng, thay đổi chờ và lịch vướng, UPDATE cũ kết thúc D và INSERT mới từ D+1 nằm trong cùng transaction. XACT_ABORT và TRY/CATCH bảo đảm rollback toàn bộ khi một bước lỗi. Procedure từ chối transaction ngoài để không vô tình rollback công việc khác của caller. Có lỗi hoặc retry phải kiểm tra lại toàn yêu cầu, không chỉ chạy lại bước INSERT.

### 5.4. Kiểm soát đồng thời A–C

[Protocol bàn giao](../gd2/a/protocol-a-c.md) dùng sp_getapplock Exclusive theo `FitLife:PT:{MaNV}`, LockOwner=Transaction, LockTimeout=5000ms, cùng database và principal public. Khóa được lấy trước đọc kiểm tra nghiệp vụ, giữ tới commit/rollback; mã trả về âm làm hủy giao tác.

Khác MaNV không tranh cùng application lock, nhưng vẫn có thể chờ khóa vật lý/range. Khi đổi PT, C phải khóa cả mã cũ/mới theo thứ tự tăng dần và kiểm tra lại. Đồng bộ A cũng khóa danh sách NV theo thứ tự tăng dần trước đọc lịch sử; có thể giữ nhiều khóa và gây chờ trong batch. Khóa theo từng NV tránh tuần tự hóa toàn bộ PT như khóa thô, nhưng tăng yêu cầu phối hợp các writer.

Chỉ A dùng khóa không đủ bảo vệ hệ thống: sau khi A commit điều chuyển, C phải đọc lại lịch sử và từ chối lịch ở CN cũ; sau khi C commit lịch vướng, A phải từ chối điều chuyển. C chưa được sửa trong phạm vi A. Kết quả mock hai session chỉ chứng minh các tình huống dùng cùng protocol đã kiểm tra, không phải chứng minh tích hợp race A–C hoàn chỉnh.

### 5.5. Đồng bộ thuộc tính suy diễn và vận hành

Procedure a_DongBoChiNhanh trong [script ghi A](../../sql/03_write_procs_a.sql) lấy ngày hiện tại theo Asia/Ho_Chi_Minh sau khi giữ khóa, lập #DeXuat cho NV. Không giai đoạn thì NULL, một giai đoạn thì CN tương ứng, nhiều giai đoạn thì lỗi 51302 và rollback toàn bộ. Chỉ UPDATE giá trị khác, so NULL tường minh. Chạy lại cùng ngày/dữ liệu cho số dòng đổi bằng 0, dù vẫn phát sinh đọc và khóa.

Vì SQL Server Express không dùng Agent cho giải pháp này, phương án vận hành là Windows Task Scheduler gọi [PowerShell đồng bộ](../../sql/ops/Invoke-AChiNhanhSync.ps1) lúc 00:00 UTC+07 và khi khởi động máy. Script dùng Windows Integrated Security, kiểm tra TLS, ghi JSONL thời điểm/trạng thái/ngày nghiệp vụ/số dòng/lỗi; tối đa ba retry ngoài lần đầu, cách 60 giây, chỉ với lỗi tạm thời. StartWhenAvailable hỗ trợ chạy bù và IgnoreNew tránh task trùng. [Hướng dẫn và giới hạn vận hành](../gd2/a/van-hanh-dong-bo.md) yêu cầu cấu hình account, certificate, log và giám sát ngày chưa thành công; task chưa được cài trên máy owner.

Trigger theo thay đổi lịch sử không tự chạy lúc lịch chuyển ngày, nên không thay scheduler. Vòng WAITFOR thường trú không được chọn. Khi chạy bù phải tính ngày hiện tại, không replay snapshot cũ vào cột hiện tại. Lỗi dữ liệu phải được xử lý nguyên nhân, không retry vô hạn.

### 5.6. Phân quyền và phạm vi bảo vệ

[Script role opt-in](../../sql/05_permissions_a.sql) tách a_personnel_operator (EXEC báo cáo/điều chuyển) và a_sync_operator (EXEC đồng bộ), DENY DML trực tiếp trên bốn bảng A. Không tự gán role cho tài khoản nhóm; ownership chaining cùng dbo cho phép procedure ghi mà user không có quyền ghi trực tiếp.

Các role này không tự giới hạn CN theo danh tính người dùng; lớp gọi phải ràng buộc phạm vi trước khi cấp API cho quản lý CN. Admin/sysadmin, role ngoài hoặc đường bảo trì không tuân protocol vẫn có thể bypass. Các API tiếp nhận, nghỉ việc và quản lý mức hoa hồng chưa có trong implementation #55; chưa mở quyền ghi thay thế cho các luồng đó. Không tạo trigger trùng kiểm tra procedure chỉ để tuyên bố mọi đường ghi đã an toàn.

## 6. Sinh dữ liệu và kiểm thử

### 6.1. Phạm vi bằng chứng

Bằng chứng gồm các kết quả trước đã lưu trên repository và kết quả chạy lại trong lượt nghiệm thu #80 ngày 22/12/2026. [Bảng nghiệm thu và expected/actual mới](../gd2/a/bao-cao-nghiem-thu.md) ghi nguồn, DB và giới hạn cho từng nhóm. Bằng chứng #59 lấy từ commit `d52cb6c`, đã merge vào main qua `49c8d8e`; đối chiếu blob xác nhận nguồn SQL không đổi sau merge. Merge code không tương đương nghiệm thu scheduler, tích hợp C hoặc đo hiệu năng.

| Issue | Bằng chứng | Kết quả đã ghi nhận | Giới hạn |
|---|---|---|---|
| #43 | [Test DDL](../../sql/tests/01_tables_a.test.sql), [thiết kế vật lý](../gd2/a/thiet-ke-vat-ly.md) | Chạy lại DDL/metadata trên DB riêng đạt; 25 ca từ chối đúng kỳ vọng | Bao gồm kiểm tra miền BIGINT, PK/FK/UNIQUE/CHECK, không chứng minh mọi quy tắc thời gian |
| #51 | [Mục kiểm thử baseline](../gd2/a/phan-tich-truy-van.md) | 29 PASS gốc; 29 ca baseline cũng đạt trong bộ #55 chạy lại | Mock C sáu thuộc tính; kiểm tra baseline, chưa là tích hợp gói/lịch C |
| #55 | [Test chức năng](../../sql/tests/02_solutions_a.test.ps1), [expected/actual](../gd2/a/ket-qua-kiem-thu-55.md) | 69 PASS, 0 FAIL chạy lại tại FitLife_A55_Test_14e7b352 | Gồm 29 ca baseline kế thừa; không cộng thành 29+69 ca độc lập |
| #59 | [Generator](../../sql/06_seed_a.sql), [validation](../../sql/tests/03_seed_a.test.sql), [kết quả kiểm thử](../gd2/a/sinh-du-lieu.md) trong PR #92 | Log gốc 21 PASS; lần timeout trước không hoàn tất; nghiệm thu #80 mới đạt 21 PASS, 0 FAIL | Đã merge PR #92 vào main; trạng thái chức năng vẫn tách khỏi tích hợp C và xác nhận phân bố |

### 6.2. Các kết quả chức năng tiêu biểu

| Tình huống | Kết quả ghi trong bằng chứng #51/#55 |
|---|---|
| Chuyển CN và đổi mức trong tháng | 5 buổi hợp lệ, CN1 200.000 + CN2 420.000 = 620.000 đồng |
| Thiếu mức hai buổi | Giữ 5 dòng phân loại, 2 bất thường; 320.000 đồng một phần, chưa đầy đủ |
| Chồng khoảng công tác/mức | Báo lỗi theo buổi; không nhân dòng để tính thêm tiền |
| Tất cả buổi bất thường | Tiền hợp lệ NULL; không biến thành tổng cuối cùng 0 |
| Mốc giờ bắt đầu 18:00 | Trước 18:00 chưa đếm lịch chờ, đúng 18:00 đã đếm |
| Lịch tương lai vướng CN cũ | Điều chuyển từ chối, không tự sửa lịch |
| INSERT lịch sử lỗi sau UPDATE | Rollback còn khoảng gốc mở, không ghi nửa giao tác |
| Khoảng hiện tại kết thúc D hoặc D+7 | Lỗi 51205 trước ghi; lịch sử/hồ sơ/lịch hẹn không đổi, transaction đóng |
| Đồng bộ và chạy lại | Đổi 2 dòng ở fixture, lần sau 0 dòng; gặp chồng khoảng thì từ chối |
| Cùng/khác PT và giải phóng khóa | Cùng PT bị chặn; khác resource lấy khóa độc lập; commit/rollback giải phóng khóa |
| User thử nghiệm | EXEC đúng role thành công; DML trực tiếp bị từ chối; ownership chain hoạt động |
| Writer đổi mức đồng thời | Báo cáo chờ commit và trả header/chi tiết cùng tổng 640.000 đồng trong fixture riêng |

Các giá trị 620.000, 320.000 và 640.000 thuộc những fixture khác nhau, không phải doanh thu/hoa hồng đo được của chuỗi. Mock C không có MaGHV, kiểm tra gói, trừ buổi, unique/trigger hoặc đường ghi chính thức C. Retry dùng lỗi tiêm và delay giả lập; log thành công có gọi SQL thật qua harness, chưa nghiệm thu kết nối TLS/service account hoặc task hoạt động thực tế.

### 6.3. Dữ liệu #59 — bằng chứng đã merge vào main

**Trạng thái ghép:** ba file #59 đã có trên main sau merge #92 (`49c8d8e`) và được đồng bộ vào nhánh nghiệm thu; mọi dẫn chiếu tương đối tới generator/validation/tài liệu seed hiện có đích thật. [Commit nguồn đã kiểm thử](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/tree/d52cb6ceae1f99e4b47d89b2d2a498bf63bad38c) được giữ nguyên qua merge. PR #91 đã đóng, PR #93 kế thừa báo cáo và tiếp tục ở trạng thái Draft; diff #93 không chứa thay đổi SQL/dữ liệu.

Generator T-SQL set-based dùng tally số và CROSS JOIN tối đa ba giai đoạn/NV, transaction ghi theo thứ tự FK. Nhận dataset, seed và ngày tham chiếu qua session context; chỉ chấp nhận DB kiểm thử FitLife_A59_* được xác nhận, từ chối bảng có dữ liệu. PK được cấp xác định trên bảng trống, không tắt constraint hoặc xóa dữ liệu dự án. Tên, địa chỉ và liên hệ đều mô phỏng.

| Thành phần | Realistic local | Large local |
|---|---:|---:|
| CHI_NHANH | 12 | 12 |
| NHAN_VIEN | 700 | 70.000 |
| PT / lễ tân / bán hàng / quản lý | 520 / 90 / 60 / 30 | 52.000 / 9.000 / 6.000 / 3.000 |
| LICH_SU_CONG_TAC | 1.000 | 100.000 |
| HOA_HONG_CHI_NHANH | 24 | 24 |
| Đang làm / nghỉ | 630 / 70 | 63.000 / 7.000 |
| NV có 1 / 2 / 3 khoảng | 500 / 100 / 100 | 50.000 / 10.000 / 10.000 |
| NV từng điều chuyển | 200 | 20.000 |

Realistic khớp dự kiến GĐ1; Large là stress test để có ít nhất 70.000 dòng tại bảng cần minh họa, không phải ước lượng quy mô sản xuất. Tỷ lệ nghỉ 10%, phân bổ ba chức vụ ngoài PT và phân bố có cấu trúc theo ID là giả định sinh dữ liệu, cần owner review. Không suy hiệu năng thực tế từ mẫu có tính quy luật này.

Với seed 20261222, ngày tham chiếu 2026-12-22, ngày tiếp nhận là 2025-12-01, các mốc chuyển là 2026-10-16/2026-11-16, giai đoạn trước kết thúc ngày 15. Người nghỉ kết thúc 2026-11-30. Mỗi CN có hai mức liền kề, mức mới từ 2026-11-16. Validation kiểm tra row count, PK/FK/UNIQUE/CHECK bật/trusted, khoảng chồng, bao phủ mức, R07 và phân bố; lỗi trả THROW. Hai bản sinh độc lập cùng seed/ngày được so tất cả cột bằng EXCEPT hai chiều. Fixture lỗi chỉ nằm trong transaction rồi rollback.

| Đại lượng | Realistic gốc #59 | Large gốc #59 | Realistic nghiệm thu #80 | Large nghiệm thu #80 |
|---|---:|---:|---:|---:|
| Thời gian lệnh sinh bản đầu, stopwatch client | 132 ms | 1.111 ms | 169 ms | 1.295 ms |
| Data allocated / log allocated | 8 / 8 MiB | 72 / 72 MiB | 8 / 8 MiB | 72 / 72 MiB |
| Data used, gồm overhead và PK/UQ | 3,5625 MiB | 15,5 MiB | 3,5625 MiB | 15,5 MiB |

Đây là thông tin thực thi generator local, không phải số đo truy vấn baseline/optimized hoặc kết luận hiệu năng #63. Dữ liệu A có lịch sử phù hợp cho ba kịch bản; báo cáo hoa hồng và lịch vướng đầy đủ còn cần dữ liệu C. Không chạy job ngày hiện tại vào DB snapshot quá khứ nếu muốn giữ nguyên dữ liệu tham chiếu.

Khi chuẩn bị PR #92 ngày 22/12/2026, đã đối chiếu log gốc đủ 21 PASS/0 FAIL và giữ nguyên hai file SQL. Lần chạy lại trên DB mới `FitLife_A59_Realistic1_cec47483` timeout client sau 180 giây khi chờ `RESOURCE_SEMAPHORE`: memory grant yêu cầu 9.704 KiB, semaphore khả dụng 8.160 KiB và SQL Server báo thiếu bộ nhớ vật lý cho tiến trình. Chưa có ca hoàn tất trong lần thử đó; không ghi nhận PASS mới. Sau hủy lệnh, bốn bảng đều có 0 dòng. Đây là lần thử trước, không được gọi 21 PASS gốc là kết quả của lần timeout. Chi tiết lịch sử nằm tại [tài liệu dữ liệu #59](../gd2/a/sinh-du-lieu.md) trong PR #92.

Sau preflight xác nhận bộ nhớ phục hồi, lượt nghiệm thu #80 thực hiện một lượt sinh mới hai bộ, mỗi bộ hai bản, trên DB riêng và **đạt lại 21 PASS, 0 FAIL**. Generator/validation dùng đúng nội dung `d52cb6c`; không tắt constraint hoặc sửa SQL. Các DB, số dòng và expected/actual mới được ghi tại [mục 4 và phụ lục B nghiệm thu](../gd2/a/bao-cao-nghiem-thu.md). PR #92 hiện đã merge; ghi chú timeout là bằng chứng của lần thử trước, không thay kết quả tái kiểm thử và không tự xác nhận mọi giả định phân bố đã được owner duyệt. Thời gian sinh mới chỉ mô tả thực thi chức năng, không dùng làm so sánh hiệu năng #63.

## 7. Thực nghiệm và đánh giá hiệu năng — chờ #63

### 7.1. Thiết kế thực nghiệm

**TODO — #63:** cần dữ liệu C phù hợp schema và hợp đồng, lịch PT có gói/nhân viên/CN/ngày hợp lệ, trạng thái và tải truy vấn đã thống nhất. Bộ mock kiểm thử chức năng không thay bộ dữ liệu thực nghiệm tích hợp. Chưa có số logical reads, CPU, elapsed time, execution plan hoặc hệ số cải thiện được công bố cho Module A.

Các cặp so sánh dự kiến gồm: A1 baseline CTE với procedure tái sử dụng bảng tạm; A3 tra lịch sử với bản lưu đã đồng bộ; A3 không/có index ứng viên; A2 kiểm tra/ghi khi không tranh chấp và khi cùng PT tranh chấp. Cả hai phía phải thỏa cùng kết quả nghiệp vụ, giữ kiểm tra bất thường và yêu cầu nhất quán. Không lấy truy vấn JOIN thiếu kiểm tra làm baseline “nhanh” rồi so với procedure đầy đủ trách nhiệm.

Trước đo phải ghi phiên bản SQL Server/compatibility level, cấu hình CPU/RAM, kích thước data/log, số dòng từng bảng, chỉ mục có sẵn, mức cô lập, tham số và phân bố lịch. Baseline đã có PK/UNIQUE từ #43; “không có index ứng viên” không có nghĩa không có mọi index. Dùng CSDL kiểm thử riêng và cùng snapshot dữ liệu cho cặp so sánh; trường hợp ghi phải chuẩn bị lại trạng thái tương đương giữa các lần.

Mẫu chuẩn bị file baseline/optimized và điều kiện chạy được ghi tại [mục 6 nghiệm thu](../gd2/a/bao-cao-nghiem-thu.md). Mẫu chỉ trích SQL để review, chưa kết nối/chạy benchmark. [Thư mục ảnh và plan](../gd2/a/img/README.md) mới có hướng dẫn, chưa có plan thực nghiệm A.

### 7.2. Phương pháp đo dự kiến

1. Đối chiếu tập kết quả và trạng thái báo cáo/transaction trước khi đo chi phí; tách sai dữ liệu khỏi sai kế hoạch truy vấn.
2. Dùng `SET STATISTICS IO ON` và `SET STATISTICS TIME ON` trong phiên đo riêng, chạy truy vấn/procedure với tham số ghi nhận. Thu toàn bộ result set để không bỏ chi phí chi tiết.
3. Lưu actual execution plan và ảnh/đầu ra vào `docs/gd2/a/img/` khi thực hiện #63. Phân tích scan/seek, estimate/actual rows, lookup, sort/aggregate, spill và cảnh báo nếu thực sự xuất hiện; không tự vẽ plan làm bằng chứng.
4. Tách lần làm nóng và các lần đo lặp; **TODO — owner chốt số lần lặp và thứ tự chạy**. Ghi median và độ phân tán phù hợp; không chọn riêng lần tốt nhất. Không xóa cache hoặc chạy tải ảnh hưởng máy dùng chung nếu chưa có kế hoạch được chấp thuận.
5. Với A2, ghi timeout/deadlock/rollback, thời gian chờ khóa và kết quả đúng khi hai session cạnh tranh; không chỉ báo thời gian một INSERT thành công. C thật cần dùng protocol trước kiểm thử race tích hợp.
6. Với MaCNHienTai, tính cả đọc danh sách, chi phí kiểm tra/đồng bộ, log/khóa và retry theo tải đã chọn. Về khái niệm, chi phí phương án lưu sẵn cho một kỳ bằng tổng chi phí các lượt SELECT cộng các lượt đồng bộ/vận hành của kỳ đó; không so SELECT đơn lẻ rồi bỏ chi phí duy trì.

STATISTICS IO/TIME không tự thay thế đo độ trễ toàn bộ thao tác client hoặc thời gian chờ ngoài SQL. Nếu dùng tổng chi phí theo tần suất giả định thì phải nêu giả định và đơn vị; không nhân median rồi gọi đó là số đo hệ thống thực. Tỷ lệ thời gian baseline/optimized chỉ tính khi hai số đã đo cùng điều kiện và tối ưu chưa làm mất nghĩa truy vấn.

### 7.3. Bảng chờ kết quả

Mọi ô **TODO** dưới đây là chưa đo, không phải 0.

| Workload / dataset / tham số | Phương án | Logical reads theo bảng | CPU ms | Elapsed ms | Lặp / phân tán | Plan / nhận xét |
|---|---|---|---|---|---|---|
| A1 — TODO dữ liệu C và kỳ/PT/CN | Baseline CTE | TODO #63 | TODO #63 | TODO #63 | TODO #63 | TODO plan thực |
| Cùng dữ liệu A1 | Procedure + #PhanLoai | TODO #63 | TODO #63 | TODO #63 | TODO #63 | TODO chi phí tempdb |
| A3 — Realistic/Large, CN TODO | Tra lịch sử | TODO #63 | TODO #63 | TODO #63 | TODO #63 | TODO plan thực |
| Cùng dữ liệu A3 | Bản lưu, chưa index ứng viên | TODO #63 | TODO #63 | TODO #63 | TODO #63 | TODO plan thực |
| Cùng dữ liệu A3 | Bản lưu + index ứng viên | TODO #63 | TODO #63 | TODO #63 | TODO #63 | TODO plan thực |
| Duy trì bản lưu trong kỳ | Đồng bộ + retry/vận hành | TODO #63 | TODO #63 | TODO #63 | TODO tải ghi | TODO số dòng đổi/khóa |
| A2 — lịch tương lai/tải TODO | Transaction + protocol C | TODO #63 | TODO #63 | TODO #63 | TODO hai session | TODO chờ khóa/rollback |

| Kết luận thực nghiệm cần bổ sung | Trạng thái |
|---|---|
| Index A3 có lợi ở quy mô và bộ lọc nào | TODO sau đo #63 |
| Lợi ích tái sử dụng bảng tạm so với chi phí tempdb/khóa | TODO sau đo #63 |
| Chi phí tổng của lưu sẵn MaCNHienTai so với tra lịch sử | TODO sau đo #63, gồm đồng bộ |
| Khả năng chịu tải/race với C thật | TODO tích hợp C và #63 |
| Có đủ căn cứ giữ/điều chỉnh index ứng viên | TODO owner quyết định theo bằng chứng |

## 8. Đánh giá giải pháp

Về tính đúng đắn, thiết kế giữ lịch sử theo khoảng ngày, dùng đúng CN/mức tại ngày tập và tách tiền hợp lệ khỏi báo cáo chưa đầy đủ. Các test chức năng đã ghi trên repo bao phủ thiếu/chồng khoảng, sai CN, rollback, khoảng đã hẹn kết thúc và bản lưu hiện tại. Cơ chế transaction và khóa theo PT tạo nền cho phối hợp writer; dữ liệu tạm giúp các output báo cáo không đọc lại nguồn khác trạng thái sau commit.

Đánh đổi chính nằm ở chi phí duy trì: SERIALIZABLE và batch đồng bộ có thể tăng chờ khóa; bảng tạm dùng tempdb; index phủ tăng dung lượng và ghi; bản lưu vị trí đòi hỏi lịch chạy, log và xử lý lỗi. Hai PT khác mã độc lập về application lock không có nghĩa độc lập mọi khóa vật lý. Không có số đo #63 nên chưa kết luận giải pháp nhanh hơn hoặc đạt một SLA thời gian cụ thể.

Các giới hạn cần giữ trong bản nộp gồm C chưa tích hợp protocol trên đường ghi thật, mock thiếu nghiệp vụ gói, scheduler/TLS/service account chưa nghiệm thu, một số API quản trị nhân sự/mức chưa có và quyền đặc quyền vẫn có thể bypass. #55 vẫn có tiêu chí review PR Module B chưa có bằng chứng hoàn tất; PR code đã merge không được diễn giải thành mọi tiêu chí issue đã xong.

### 8.1. Tổng hợp acceptance criteria

Kết quả nghiệm thu chi tiết theo từng tiêu chí và giới hạn nằm tại [bảng NT01–NT41](../gd2/a/bao-cao-nghiem-thu.md). PASS trong một phạm vi kiểm thử không tự suy thành toàn Issue #80 đạt.

| Phạm vi / tiêu chí | Bằng chứng hiện có | Kết luận và phần thiếu |
|---|---|---|
| #43 thiết kế vật lý và toàn vẹn cấp bảng | DDL/metadata chạy lại; 25 ca từ chối đúng kỳ vọng | PASS cấp bảng, không tự chống mọi khoảng chồng |
| #47/#51 kịch bản, ma trận và baseline | Ba kịch bản, I/R/U/D; 29 baseline trong bộ 69 mới | PASS phạm vi tài liệu và mock; giữ nhãn KB-A1 hoa hồng/KB-A2 điều chuyển dù #80 đảo nhãn |
| #55 giải pháp/script/lý do/PR/review B | Ba procedure, index ứng viên, role, protocol; 69 PASS mới, code đã merge | Chức năng đã thử đạt; BLOCKED review B và tích hợp C thật |
| #59 số dòng và toàn vẹn FK | 21 PASS mới; NV Large 70.000, LSCT 100.000 | PASS chức năng dữ liệu A; PR #92 đã merge, không suy thành tích hợp C đã đạt |
| #63 trước/sau, IO/TIME và actual plan | Chỉ phương pháp, mẫu chuẩn bị và bảng TODO | BLOCKED dữ liệu C; chưa kết luận cải thiện |
| #80 đầy đủ API quản trị, bảo vệ mọi writer và web | Main chỉ có ba procedure, không có app/ | FAIL về mức hoàn thiện; SQL còn thiếu cần owner phân công, implementation Web thuộc thành viên phụ trách Web, không assign cho Hậu |
| Scheduler môi trường thật và giới hạn CN tại caller | Có template/log/retry test; chưa có triển khai thật hoặc caller | Vận hành NOT VERIFIED; caller theo CN chưa đáp ứng |
| #71 báo cáo và đánh giá cá nhân | Có 9 phần và bảng đối chiếu | Bản thảo chưa đủ điều kiện đóng; #63 và owner xác nhận cá nhân còn chờ |
| #78 ghép ứng dụng và review vòng tròn | Chưa có bằng chứng end-to-end | BLOCKED A/B/C/D |

Trách nhiệm NT24/NT35/NT36/NT37 được tách tại [mục 5 nghiệm thu](../gd2/a/bao-cao-nghiem-thu.md): caller/auth/API/màn hình thuộc thành viên phụ trách Web; owner nhóm chốt người viết SP SQL còn thiếu và quyền/writer liên quan. Không gán implementation mới cho Hậu, đặc biệt không assign Web cho Hậu; Hậu bàn giao thiết kế/SQL và bằng chứng đã có. Blocker B/C có owner, dependency và exit criteria cụ thể; đổi trạng thái cần bằng chứng tương ứng.

Không phát hiện regression trong các bộ chức năng vừa chạy. Các chức năng thiếu so với #80, khoảng trống quyền caller và chưa bảo vệ mọi đường ghi là vấn đề tồn đọng thực tế, không được che bằng tổng số PASS. Khác biệt kiểu dữ liệu khóa/tiền chưa được xác minh với DDL B/C chính thức; nguồn D hiện có dùng INT cho MaCN/MaNV và BIGINT cho tiền, phù hợp A về kiểu nhưng chưa là kiểm thử tích hợp D.

Sau benchmark cần cập nhật mục 7 bằng đầu ra thật, đối chiếu tính đúng ở cùng dữ liệu, xem lại index ứng viên và phạm vi khóa nếu chi phí không phù hợp. Kết luận hiệu năng cuối cùng phải gắn với dataset, tham số và tải thực nghiệm, không khái quát bộ stress thành quy mô sản xuất.

## 9. Đánh giá cá nhân — phần cần owner xác nhận

### 9.1. Sản phẩm thuộc phạm vi thành viên Module A

Theo phân công, Nguyễn Phúc Hậu phụ trách Module A. Bảng dưới ghi nhận sản phẩm có bằng chứng trong repository/local, không quy toàn bộ thao tác cho một cá nhân hoặc suy tỷ lệ đóng góp từ số dòng code.

| Công việc | Bằng chứng / kết quả | Trạng thái |
|---|---|---|
| GĐ1 nghiệp vụ, tần suất, logic A | [Hồ sơ GĐ1 A](../gd1/a/README.md) và thiết kế tổng | Có trên repo |
| #43 thiết kế vật lý và bảng cơ sở | DDL, từ điển dữ liệu, test constraint | Đã có trên main |
| #47 kịch bản nghiệp vụ | Ba kịch bản liên kết, ví dụ và tần suất | Đã có trên main |
| #51 ma trận và phân tích truy vấn | Baseline, ước lượng, kiểm thử ghi nhận | Đã có trên main |
| #55 cài đặt/kiểm thử giải pháp | Procedure, index ứng viên, protocol, role, vận hành; 69 ca chạy lại đạt | Code có trên main; issue còn phần phối hợp/review |
| #59 dữ liệu | Hai bộ và validation; 21 kiểm tra gốc, một lần timeout, nghiệm thu #80 mới đạt lại 21 PASS | Đã merge vào main qua PR #92, commit `49c8d8e` |
| #63 thực nghiệm | Khung phương pháp và bảng chờ ở mục 7 | Chưa thực hiện; chờ C |
| #71 báo cáo | Tổng hợp nội dung hiện có, phân biệt bằng chứng và TODO | Bản thảo chờ owner review |

### 9.2. Kiến thức áp dụng và hạn chế

Các sản phẩm sử dụng mô hình thực thể–kết hợp, khóa và phụ thuộc hàm, chuẩn hóa, ràng buộc miền/tham chiếu/liên bộ, thiết kế index theo đường truy cập, transaction/isolation, khóa ứng dụng và kiểm thử bằng tình huống lỗi. Điểm cần vận dụng xuyên suốt là tách trạng thái hiện tại khỏi dữ liệu lịch sử và tách tính đúng truy vấn khỏi hiệu quả thực thi.

Hạn chế hiện tại là bằng chứng chủ yếu ở mức chức năng và mock, chưa có thực nghiệm tích hợp/hiệu năng để đánh giá đầy đủ các quyết định vật lý. Khả năng bảo vệ phương án trước giảng viên cần dựa trên cả lý do thiết kế và số đo sắp bổ sung, không chỉ số test PASS.

**TODO — owner xác nhận trước khi nộp:** mô tả chính xác phần tự thực hiện, phần dùng công cụ hỗ trợ, các quyết định review/phối hợp thực tế; khó khăn và bài học cá nhân; xác nhận sản phẩm #59 và đóng góp trong ghép báo cáo nhóm. Không gán điểm, tỷ lệ phần trăm hoặc nhận xét năng lực cá nhân khi chưa có xác nhận. Sau #63 cần bổ sung phần tự đánh giá kết quả thực nghiệm và những quyết định đã điều chỉnh từ bằng chứng.
