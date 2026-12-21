# GĐ2 Module A — Thiết kế vật lý

Thiết kế vật lý cho bốn bảng `CHI_NHANH`, `NHAN_VIEN`, `LICH_SU_CONG_TAC`, `HOA_HONG_CHI_NHANH`, thuộc bước 2.0 — [issue #43](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/43). Script tạo bảng: [sql/01_tables_a.sql](../../../sql/01_tables_a.sql). Sáu quyết định đã được owner Module A xác nhận được ghi tại mục 7.

## 1. Căn cứ và đối chiếu logic

- [Thiết kế tổng GĐ1](../../gd1/thiet-ke-tong.md): mục 1–2 (quan hệ, PK, AK, PTH), mục 4 (miền và NULL), mục 5 (FK, không cascade), R01–R03, R07–R09 và R15, R18, R25.
- [ERD](../../gd1/erd.png), [diễn giải ERD](../../gd1/erd-tong.md), [lược đồ quan hệ](../../gd1/luoc-do-logic.png) và nguồn `.drawio`.
- [Quy trình A](../../gd1/a/quy-trinh.md), QT-A01–A09; [quyết định nhóm](../../quyet-dinh.md) #6, #7, #12–#14, #17, #20–#21; [phân công](../../phan-cong.md), bước 2.0; [ghi chú GĐ2](../ghi-chu-trien-khai.md).
- [Tần suất A](../../gd1/a/bang-tan-suat.md) và [khối lượng dữ liệu dự kiến](../../quyet-dinh.md#khối-lượng-sinh-dữ-liệu-giai-đoạn-2): 12 chi nhánh, khoảng 700 nhân viên, 1.000 giai đoạn công tác và 24 khoảng mức hoa hồng.

| Quan hệ | PK | AK → UNIQUE | Các phụ thuộc hàm theo thiết kế GĐ1 |
|---|---|---|---|
| CHI_NHANH | MaCN | Không | MaCN → TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChua |
| NHAN_VIEN | MaNV | Không | MaNV → HoTen, SDT, ChucVu, MaCNHienTai, LuongCoBan |
| LICH_SU_CONG_TAC | MaLSCT | (MaNV, NgayBatDau) | MaLSCT → các cột còn lại; (MaNV, NgayBatDau) → MaLSCT, MaCN, NgayKetThuc |
| HOA_HONG_CHI_NHANH | MaHHCN | (MaCN, NgayBatDau) | MaHHCN → các cột còn lại; (MaCN, NgayBatDau) → MaHHCN, NgayKetThuc, MucHoaHongMoiBuoi |

Cả bốn quan hệ đạt BCNF theo thiết kế GĐ1. Các ràng buộc UNIQUE được khai báo theo hai khóa ứng viên trong bảng trên.

## 2. Quy ước vật lý và lý do

| Nhóm dữ liệu | Lựa chọn | Lý do và giới hạn |
|---|---|---|
| Bốn PK mã | `INT IDENTITY(1,1)` | Mã nội bộ tự sinh, 4 byte, đủ 2.147.483.647 giá trị dương, dư so với khối lượng A. Owner A xác nhận giữ kiểu mã này (D01). IDENTITY sinh mã, PK mới bảo đảm duy nhất; mã có thể có khoảng trống, không mang ý nghĩa thứ tự nghiệp vụ |
| FK mã | `INT`, không IDENTITY | Trùng kiểu PK đích; các cột tham chiếu MaCN/MaNV của B/C/D cần thống nhất kiểu theo D01 |
| Tên và địa chỉ | `NVARCHAR(100)` / `NVARCHAR(255)` | Unicode tiếng Việt, độ dài biến thiên; Owner A xác nhận độ dài 100 cho tên chi nhánh/họ tên, 255 cho địa chỉ (D04). Không dùng MAX vì dữ liệu ngắn, có cấu trúc |
| SĐT | `VARCHAR(20)` | Giữ số 0 đầu và dấu +, không dùng số để tính toán. Dự kiến ký tự ASCII, cho cả mã quốc gia và dấu phân cách; GĐ1 chưa có mẫu số/độ dài nên không CHECK 10 chữ số hoặc UNIQUE. Owner A xác nhận giữ kiểu và độ dài (D04) |
| Chức vụ | `NVARCHAR(30)` | Đủ chuỗi dài nhất `Nhân viên bán hàng`, có dấu; CHECK bốn giá trị GĐ1, hằng chuỗi có tiền tố N |
| Tiền | `BIGINT` | Số nguyên đồng Việt Nam, 8 byte; CHECK không âm, cho phép 0. Owner Module A đã xác nhận lựa chọn BIGINT cho LuongCoBan và MucHoaHongMoiBuoi. Giới hạn kiểu không phải trần tiền nghiệp vụ |
| Ngày | `DATE` | GĐ1 quy định ngày, không có điều chuyển giữa ngày; 3 byte. Hai biên đều bao gồm, không thay bằng khoảng nửa mở hay ngày sentinel |
| Giờ | `TIME(0)` | Giờ trong ngày chính xác đến giây, 3 byte; độ chính xác đề xuất cần xác nhận theo P03. Quy tắc giờ tròn của GĐ1 áp dụng cho giờ bắt đầu lịch PT |
| Sức chứa | `INT` + CHECK > 0 | Số nguyên, 4 byte, không tự đặt trần theo ước lượng. Chỉ dùng báo cáo, không chặn check-in |

Không thay đổi collation của CSDL hay ép collation riêng: so sánh chuỗi (kể cả CHECK chức vụ) theo collation CSDL đích. Độ dài NVARCHAR tính theo đơn vị mã UTF-16; các chữ tiếng Việt thông dụng nằm trong giới hạn trên. P03 cần xác nhận collation/phiên bản và độ chính xác giờ. Chuyển đầu vào có phần lẻ sang `BIGINT` có thể làm mất phần lẻ; `TIME(0)` cũng mất phần giây lẻ. Bên nhập liệu phải kiểm tra trước chuyển kiểu nếu cần từ chối thay vì làm tròn; CHECK trên giá trị đã lưu không khôi phục được đầu vào gốc.

### Lựa chọn kiểu tiền: INT, BIGINT và DECIMAL(18,0)

Owner Module A xác nhận dùng **BIGINT** cho `LuongCoBan` và `MucHoaHongMoiBuoi`. Hai cột tiếp tục NOT NULL và CHECK >= 0; các thuộc tính và ràng buộc khác giữ nguyên.

| Kiểu | Dung lượng mỗi giá trị (không nén) | Giá trị không âm lớn nhất | Trade-off |
|---|---|---|---|
| INT | 4 byte | 2.147.483.647 | Có thể đủ cho lương và mức hoa hồng dự kiến, nhưng GĐ1 chưa xác định trần nghiệp vụ; giới hạn nhỏ hơn hai lựa chọn còn lại |
| BIGINT | 8 byte | 9.223.372.036.854.775.807 | Biểu diễn trực tiếp số nguyên đồng, phù hợp quyết định owner; không hỗ trợ phần lẻ tiền |
| DECIMAL(18,0) | 9 byte | 999.999.999.999.999.999 | Cũng biểu diễn chính xác tiền nguyên đồng; khi cần phần lẻ phải thay scale và đánh giá lại miền giá trị |

Các miền trên áp dụng cùng CHECK >= 0. Chênh lệch BIGINT và DECIMAL(18,0) chỉ là 1 byte mỗi giá trị theo dung lượng kiểu thông thường; với quy mô bảng A, đây không phải lý do chính để đổi kiểu. Chưa có phép đo để kết luận kiểu nào nhanh hơn. Khi tính tổng hoặc nhân số buổi, kết quả vẫn có thể vượt miền BIGINT; cần chọn kiểu trung gian phù hợp khi triển khai truy vấn, không đổi các cột khác trong bước này.

Nguồn: [Microsoft Learn — các kiểu số nguyên](https://learn.microsoft.com/en-us/sql/t-sql/data-types/int-bigint-smallint-and-tinyint-transact-sql) và [decimal/numeric](https://learn.microsoft.com/en-us/sql/t-sql/data-types/decimal-and-numeric-transact-sql).

Đối chiếu liên module sau khi fetch origin:

| Nguồn | Khóa tham chiếu A | Kiểu tiền | Kết luận |
|---|---|---|---|
| `origin/main` | GĐ1 quy định MaCN/MaNV là mã, chưa có DDL GĐ2 B/C/D | Tiền nguyên đồng theo GĐ1 | Phù hợp miền logic; chưa đủ căn cứ xác nhận kiểu vật lý B/C |
| [DDL D tại commit 636e209](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/blob/636e2093cefd973c47a76c22839c5f3c309db6ca/sql/01_tables_d.sql), nhánh `origin/d/gd2-module-d` | TON_KHO.MaCN, HOA_DON.MaCN/MaNV là INT | GiamGia, TongTien, DonGia là BIGINT | Tương thích với khóa INT và tiền BIGINT của A |

Các nhánh remote B và tài liệu logic hiện có chưa cung cấp DDL GĐ2 B/C. Không có xung đột kiểu được phát hiện trong các DDL đã có; kiểm tra tích hợp B/C được thực hiện khi script tương ứng sẵn sàng. Các bảng demo trong nhánh D không thay thế schema chính thức của B/C và không được ghép vào A. Sáu quyết định owner xác nhận áp dụng cho Module A, không thay đổi schema chung.

## 3. Từ điển dữ liệu

`—` ở DEFAULT nghĩa là **không khai báo DEFAULT constraint**. Mọi cột ghi rõ NULL/NOT NULL, không lệ thuộc thiết lập phiên. PK đều NOT NULL và có IDENTITY; IDENTITY không phải DEFAULT constraint. Ba cột nullable nếu bị bỏ khỏi INSERT sẽ nhận NULL theo SQL Server, không phải giá trị nghiệp vụ được suy ra tự động.

### 3.1. CHI_NHANH

| Cột | Kiểu SQL Server | NULL | Khóa / CHECK | DEFAULT | Ý nghĩa / lý do cụ thể |
|---|---|---|---|---|---|
| MaCN | INT IDENTITY(1,1) | Không | PK_CHI_NHANH | — | Mã nội bộ, không dùng TINYINT dù hiện chỉ 12 dòng; thống nhất mã tham chiếu |
| TenCN | NVARCHAR(100) | Không | — | — | Tên có dấu; không giả định duy nhất |
| DiaChi | NVARCHAR(255) | Không | — | — | Địa chỉ có dấu, dài hơn tên |
| SDT | VARCHAR(20) | Không | — | — | Chuỗi liên hệ, giữ 0 đầu; không giả định duy nhất |
| GioMoCua | TIME(0) | Không | CK_CHI_NHANH_GioHoatDong | — | Giờ mở trong ngày |
| GioDongCua | TIME(0) | Không | Cùng CHECK: GioMoCua < GioDongCua | — | Không nhận bằng giờ mở hoặc qua đêm theo QT-A01 |
| SucChua | INT | Không | CK_CHI_NHANH_SucChua: SucChua > 0 | — | Không mặc định 0/100 vì phải nhập sức chứa thật |

### 3.2. NHAN_VIEN

| Cột | Kiểu SQL Server | NULL | Khóa / CHECK | DEFAULT | Ý nghĩa / lý do cụ thể |
|---|---|---|---|---|---|
| MaNV | INT IDENTITY(1,1) | Không | PK_NHAN_VIEN | — | Mã nội bộ, đổi chức vụ ngoài phạm vi phải tiếp nhận với mã mới |
| HoTen | NVARCHAR(100) | Không | — | — | Họ tên Unicode |
| SDT | VARCHAR(20) | Không | — | — | SĐT nhân viên; GĐ1 không yêu cầu UNIQUE |
| ChucVu | NVARCHAR(30) | Không | CK_NHAN_VIEN_ChucVu: IN (N'PT', N'Lễ tân', N'Quản lý chi nhánh', N'Nhân viên bán hàng') | — | Nhập rõ chức vụ khi tiếp nhận, không mặc định PT |
| MaCNHienTai | INT | Có | FK_NHAN_VIEN_CHI_NHANH_MaCNHienTai | — | Bản lưu sẵn từ lịch sử, NULL khi nghỉ việc theo R07; không dùng mã 0 |
| LuongCoBan | BIGINT | Không | CK_NHAN_VIEN_LuongCoBan: LuongCoBan >= 0 | — | Lương hiện tại nguyên VNĐ; không mặc định 0 để che thiếu thông tin |

### 3.3. LICH_SU_CONG_TAC

| Cột | Kiểu SQL Server | NULL | Khóa / CHECK | DEFAULT | Ý nghĩa / lý do cụ thể |
|---|---|---|---|---|---|
| MaLSCT | INT IDENTITY(1,1) | Không | PK_LICH_SU_CONG_TAC | — | Giữ khóa thay thế GĐ1, không đổi PK sang khóa ghép |
| MaNV | INT | Không | FK_LICH_SU_CONG_TAC_NHAN_VIEN_MaNV; thuộc UQ | — | Bắt buộc xác định nhân viên |
| MaCN | INT | Không | FK_LICH_SU_CONG_TAC_CHI_NHANH_MaCN | — | Bắt buộc chi nhánh công tác trong khoảng |
| NgayBatDau | DATE | Không | Thuộc UQ_LICH_SU_CONG_TAC_MaNV_NgayBatDau | — | Có hiệu lực từ đầu ngày này; tiếp nhận hôm nay hoặc điều chuyển ngày mai do nghiệp vụ quyết định |
| NgayKetThuc | DATE | Có | CK_LICH_SU_CONG_TAC_KhoangNgay: IS NULL OR NgayKetThuc >= NgayBatDau | — | Bao gồm hết ngày kết thúc; NULL = chưa xác định, không đồng nghĩa chắc chắn đang hiệu lực hôm nay |

UQ là `UNIQUE (MaNV, NgayBatDau)`, đúng AK. Khoảng bắt đầu = kết thúc là hợp lệ (một ngày). Không thêm ChucVu vào lịch sử.

### 3.4. HOA_HONG_CHI_NHANH

| Cột | Kiểu SQL Server | NULL | Khóa / CHECK | DEFAULT | Ý nghĩa / lý do cụ thể |
|---|---|---|---|---|---|
| MaHHCN | INT IDENTITY(1,1) | Không | PK_HOA_HONG_CHI_NHANH | — | Mã khoảng mức, giữ PK GĐ1 |
| MaCN | INT | Không | FK_HOA_HONG_CHI_NHANH_CHI_NHANH_MaCN; thuộc UQ | — | Chi nhánh áp dụng mức |
| NgayBatDau | DATE | Không | Thuộc UQ_HOA_HONG_CHI_NHANH_MaCN_NgayBatDau | — | Ngày bắt đầu hiệu lực, không tự lấy GETDATE() |
| NgayKetThuc | DATE | Có | CK_HOA_HONG_CHI_NHANH_KhoangNgay: IS NULL OR NgayKetThuc >= NgayBatDau | — | Kết thúc bao gồm ngày này, NULL là chưa xác định kết thúc; khoảng có thể đang chờ đến ngày mai |
| MucHoaHongMoiBuoi | BIGINT | Không | CK_HOA_HONG_CHI_NHANH_MucHoaHongMoiBuoi: MucHoaHongMoiBuoi >= 0 | — | Số tiền nguyên đồng/buổi, không phải phần trăm; 0 hợp lệ nhưng phải nhập tường minh |

UQ là `UNIQUE (MaCN, NgayBatDau)`, đúng AK. Không lưu tổng tiền chốt tháng hoặc số buổi trong bảng mức.

## 4. Chính sách FK và thao tác cha–con

Quy ước tên: `PK_<bảng>`, `FK_<con>_<cha>_<cột FK>`, `UQ_<bảng>_<các cột>`, `CK_<bảng>_<miền/điều kiện>`. Không có DF vì GĐ1 không quy định giá trị mặc định cho A; mọi dữ liệu bắt buộc phải được cung cấp, ngoại trừ PK tự sinh. Chỉ mục do SQL Server tạo để thực thi PK/UNIQUE là cấu trúc ràng buộc bắt buộc, không phải index tối ưu thuộc bước 2.3; script không tạo index bổ sung.

| Constraint FK | Con → cha | NULL | ON DELETE | ON UPDATE |
|---|---|---|---|---|
| FK_NHAN_VIEN_CHI_NHANH_MaCNHienTai | NHAN_VIEN.MaCNHienTai → CHI_NHANH.MaCN | Có | NO ACTION | NO ACTION |
| FK_LICH_SU_CONG_TAC_NHAN_VIEN_MaNV | LICH_SU_CONG_TAC.MaNV → NHAN_VIEN.MaNV | Không | NO ACTION | NO ACTION |
| FK_LICH_SU_CONG_TAC_CHI_NHANH_MaCN | LICH_SU_CONG_TAC.MaCN → CHI_NHANH.MaCN | Không | NO ACTION | NO ACTION |
| FK_HOA_HONG_CHI_NHANH_CHI_NHANH_MaCN | HOA_HONG_CHI_NHANH.MaCN → CHI_NHANH.MaCN | Không | NO ACTION | NO ACTION |

- INSERT/UPDATE FK khác NULL phải trỏ tới PK tồn tại. `MaCNHienTai = NULL` hợp lệ ở cấp FK; FK không chứng minh nhân viên đã nghỉ thật hay đồng bộ đúng R07.
- Xóa chi nhánh đang có nhân viên hiện tại, lịch sử công tác hoặc mức hoa hồng sẽ bị từ chối. Không CASCADE làm mất lịch sử, không SET NULL biến nhân viên đang làm thành nghỉ việc. Chi nhánh chưa có con vẫn xóa được ở cấp DDL, dù QT-A01 cấm: cần kiểm soát quyền/đường ghi ở bước sau.
- Xóa nhân viên có lịch sử công tác bị chặn. Cho nghỉ việc là đóng lịch sử, giữ hồ sơ rồi đồng bộ NULL theo QT-A09. FK từ lịch hẹn và hóa đơn tới MaNV, MaCN thuộc script của C/D.
- NO ACTION khi cập nhật khóa ngăn đổi khóa đang được con tham chiếu; không lan truyền thay mã vào lịch sử. Riêng PK IDENTITY SQL Server không cho UPDATE trực tiếp. Sửa tên, SĐT, lương không kích hoạt hành động FK vì PK không đổi. Sửa FK MaCN trên một dòng lịch sử sang cha hợp lệ vẫn qua FK, nên cần quy tắc chống hồi tố ở tầng nghiệp vụ.
- Xóa trực tiếp một dòng lịch sử hoặc hoa hồng không bị FK từ chính dòng đó ngăn cản; FK chỉ bảo vệ quan hệ tham chiếu. Các thao tác sửa/xóa lịch sử còn ảnh hưởng R18/R25 dù lịch/hóa đơn không FK trực tiếp tới MaLSCT.

Theo [Microsoft Learn — CREATE TABLE](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-table-transact-sql), NO ACTION từ chối xóa/cập nhật cha có con tham chiếu. Theo [decimal/numeric](https://learn.microsoft.com/en-us/sql/t-sql/data-types/decimal-and-numeric-transact-sql) và [time](https://learn.microsoft.com/en-us/sql/t-sql/data-types/time-transact-sql), precision/scale và độ chính xác thời gian là thuộc tính của kiểu lưu trữ, cần kiểm tra đầu vào khi chuyển kiểu.

## 5. Ràng buộc DDL bảo đảm và phần còn lại

| Quy tắc / nguồn | DDL bước 2.0 | Giới hạn / trách nhiệm bước nghiệp vụ sau |
|---|---|---|
| PK, AK, bốn FK; NULL theo mục 4 GĐ1 | Đủ 4 PK, 2 UQ, 4 FK; đúng 3 cột NULL | Không suy thêm khóa SĐT/tên |
| R01: giờ mở < đóng, sức chứa > 0 | Hai CHECK của CHI_NHANH | Không hỗ trợ qua đêm |
| R02: chức vụ thuộc danh mục, lương >= 0; khoảng công tác hợp lệ | Ba CHECK ở NV/LSCT | Chức vụ bất biến là điều kiện trước–sau UPDATE, CHECK danh mục không bảo đảm |
| R03: mức >= 0, khoảng mức hợp lệ | Hai CHECK của HOA_HONG_CHI_NHANH | Không bảo đảm đúng mức tại ngày của một buổi PT |
| R07: MaCNHienTai khớp giai đoạn hôm nay | Chỉ FK tồn tại CN | QT-A02 ghi NV + lịch sử nguyên tử; QT-A05 đồng bộ 00:00 Asia/Saigon. Khi job trễ, nghiệp vụ tra lịch sử |
| R08/R09: không chồng khoảng theo NV/CN | UQ chỉ chống trùng ngày bắt đầu | CHECK từng dòng không so sánh các dòng khác; nghiệp vụ và transaction chống chồng khoảng, kể cả ghi đồng thời, thuộc Issue #55 theo D02 |
| Mỗi NV >= 1 giai đoạn; mỗi CN >= 1 khoảng mức (ERD) | FK chỉ bảo đảm chiều con → cha | Tạo cha và dòng con đầu trong cùng giao dịch. FK không ép cha phải có con |
| QT-A03/A09: đóng D, mở D+1; CN đích khác; chặn lịch vướng; không hồi tố | Chỉ CHECK khoảng ngày | Cần dữ liệu lịch PT và kiểm soát đồng thời; không dùng CHECK với GETDATE() vì đây là điều kiện tại thời điểm thao tác |
| QT-A07: mức mới từ mai; không sửa lịch sử, không thay hai lần cùng ngày | Không thực thi đầy đủ | Mức khởi tạo là trường hợp riêng; ngày hiệu lực và dữ liệu cũ cần nghiệp vụ kiểm tra |
| Cố định 12 CN, không xóa CN/lịch sử (QT-A01, quy tắc 7) | Không COUNT/CHECK liên dòng, không phân quyền ở đây | Seed đúng 12; quyền và đường ghi kiểm soát việc thêm/xóa. Không thêm trạng thái đóng CN vào schema |
| R15, R18, R25: giờ lịch hợp lệ, PT đúng chức vụ/CN tại NgayTap, hóa đơn đúng CN ngày lập | Bảng A cung cấp dữ liệu | C/D và A phối hợp kiểm tra khi ghi và khi sửa giờ/lịch sử; FK đơn không kiểm tra bao phủ thời gian |

Ví dụ giới hạn UQ: cùng NV có `[2026-11-01, 2026-11-15]` và `[2026-11-10, NULL]` vẫn khác ngày bắt đầu, nên qua UQ nhưng vi phạm R08. Tương tự cho mức hoa hồng theo CN. Hai khoảng `[01,15]` và `[15,20]` chồng một ngày; khoảng kế tiếp hợp lệ phải bắt đầu từ ngày 16. Không thêm unique filtered index cho khoảng mở vì nằm ngoài phạm vi và vẫn không giải quyết mọi chồng lấn.

NOT NULL không cấm chuỗi rỗng/toàn khoảng trắng. QT-A01/A02 yêu cầu dữ liệu bắt buộc đủ, QT-A04 có kiểm tra định dạng, nhưng GĐ1 chưa đặc tả chuẩn hóa chuỗi/SĐT. DDL chưa tự thêm miền chuỗi mới; bên nhập liệu phải kiểm tra dữ liệu có ý nghĩa. Nếu nhóm muốn ràng buộc khoảng trắng/định dạng tại bảng, cần thống nhất điều kiện cụ thể ở bước nghiệp vụ; D04 giữ nguyên DDL hiện tại.

## 6. Thuộc tính suy diễn

- `NHAN_VIEN.MaCNHienTai`: **giữ lưu trữ** đúng thiết kế logic/ERD và quyết định #13, không chuyển thành computed column/view hoặc bỏ cột. Đây là dữ liệu suy từ quan hệ khác và ngày hiện tại; job cập nhật đầu ngày, FK chỉ kiểm tra CN tồn tại. Ngày chuyển D vẫn đọc CN cũ, D+1 mới đổi. Ngày cần độ chính xác nghiệp vụ phải tra lịch sử, không tin bản lưu nếu job trễ.
- Chi nhánh tại ngày X: tính động từ `LICH_SU_CONG_TAC` theo `NgayBatDau <= X AND (NgayKetThuc IS NULL OR X <= NgayKetThuc)`.
- Hoa hồng PT tháng: **tính động**, mỗi lịch Đã hoàn thành tính một lần theo mức CN tại NgayTap; không lưu tổng/chốt kỳ theo quyết định #6/#14. Nếu mức đổi giữa tháng, cộng tiền từng buổi hoặc nhóm thêm theo khoảng mức; không lấy tổng số buổi nhân mức hiện tại. Giữ lịch sử và bảo vệ dữ liệu cũ là điều kiện bắt buộc để tính lại ổn định; DDL này chưa tự bảo đảm chống sửa/xóa hồi tố.
- `LuongCoBan`, `MucHoaHongMoiBuoi` là dữ liệu gốc nhập vào, không phải số suy diễn; không thêm lịch sử lương vì ngoài phạm vi GĐ1.

## 7. Quyết định owner đã xác nhận và công việc tiếp theo

Owner Module A đã review và xác nhận sáu quyết định sau cho Issue #43:

| Mã | Quyết định đã chốt | Lý do và trade-off |
|---|---|---|
| D01 | Giữ INT IDENTITY(1,1) cho cả bốn PK; FK tương ứng dùng INT | Mã nội bộ tự sinh, phù hợp khối lượng A và kiểu khóa trong DDL D. Mã có thể có khoảng trống, không biểu diễn mã nghiệp vụ có tiền tố |
| D02 | Chống chồng khoảng bằng ràng buộc nghiệp vụ và transaction tại [Issue #55](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/55) | Giữ đúng R08/R09 mà không đổi mô hình logic. UNIQUE ngày bắt đầu chỉ bảo vệ AK; DDL #43 vẫn có thể nhận khoảng chồng. #55 phải kiểm tra cả trường hợp ghi đồng thời |
| D03 | Giữ MaCNHienTai và đồng bộ bằng scheduled job ở giai đoạn triển khai sau | Giữ bản lưu sẵn theo R07 và quyết định GĐ1 #13 để đọc hiện tại. Đổi lại cần đồng bộ đầu ngày; nghiệp vụ cần vị trí chính xác phải tra lịch sử khi job trễ |
| D04 | Giữ kiểu/độ dài chuỗi và CHECK chức vụ hiện tại | Unicode cho tên/địa chỉ/chức vụ, VARCHAR(20) cho SĐT, danh mục chức vụ đúng GĐ1. Giới hạn chuỗi là giới hạn lưu trữ đã chốt cho A; CHECK chức vụ không bảo đảm chức vụ bất biến qua UPDATE, NOT NULL không cấm chuỗi trắng |
| D05 | Dùng BIGINT cho LuongCoBan và MucHoaHongMoiBuoi, giữ NOT NULL và CHECK >= 0 | Biểu diễn nguyên đồng Việt Nam; không lưu phần lẻ. Trade-off với INT/DECIMAL(18,0) ở mục 2; không dựa vào tuyên bố tăng hiệu năng |
| D06 | Mọi FK giữ ON DELETE NO ACTION, ON UPDATE NO ACTION | Chặn thao tác cha làm mất tham chiếu, giữ dữ liệu lịch sử. Cần xử lý nghiệp vụ nghỉ việc thay vì DELETE; NO ACTION không tự cấm xóa dòng lịch sử hoặc cha chưa có con |

Các mục tiếp theo không làm thay đổi DDL của Issue #43:

| Nội dung | Trạng thái / phạm vi tiếp theo |
|---|---|
| R08/R09 và kiểm soát transaction khi điều chuyển/đổi mức | Đã phân công sang Issue #55 theo D02 |
| Job đồng bộ MaCNHienTai | Triển khai sau theo D03; không tạo job trong #43 |
| Chức vụ bất biến, cấm hồi tố/xóa lịch sử, chuẩn hóa dữ liệu nhập | Kiểm soát tại bước nghiệp vụ; giữ nguyên các CHECK đã chốt |
| P03: phiên bản SQL Server và collation chung | DDL dùng cú pháp SQL Server 2012+; đã chạy trên SQL Server 2022 Express, kế thừa collation CSDL. Việc chốt môi trường toàn nhóm và độ chính xác giờ khi tích hợp thực hiện sau |
| P05: ngày bắt đầu khoảng mức đầu tiên | Chọn tại bước seed; không DEFAULT ngày/mức hoặc tự lấp khoảng trống |
| P06: cách hiển thị nhiều mức hoa hồng trong tháng | Chốt tại bước báo cáo; tiền vẫn cộng theo mức của từng buổi, không thêm tổng chốt vào bảng |
| Tương thích B/C | Đối chiếu DDL khi có script; kết quả kiểm tra các nguồn hiện có tại mục 2 |

## Đối chiếu acceptance criteria Issue #43

| Tiêu chí | Bằng chứng |
|---|---|
| Script tạo bảng module tại sql/01_tables_a.sql | Đủ CHI_NHANH, NHAN_VIEN, LICH_SU_CONG_TAC, HOA_HONG_CHI_NHANH; 23 cột, 4 PK, 2 AK/UNIQUE, 4 FK và chính sách NULL giữ đúng GĐ1 |
| Chạy thử không lỗi | Kiểm thử tự động ở mục 8 chạy chính DDL, kiểm tra metadata và ràng buộc trên SQL Server |
| Chạy đầu tiên, không phụ thuộc module khác | Tất cả FK của A nằm trong bốn bảng A; thứ tự tạo không có vòng phụ thuộc |

Các phần nghiệp vụ được owner chuyển sang giai đoạn sau không thuộc acceptance criteria tạo bảng của #43. Không có blocker tạo bảng trong phạm vi đã chốt; việc ghép B/C và chốt môi trường chung vẫn cần kiểm tra ở bước tích hợp.

## 8. Chạy và kiểm tra

Chọn CSDL đích **trống đối với bốn bảng A**, không chạy nhầm master; tài khoản có quyền CREATE TABLE trên dbo. A tự chứa mọi bảng phụ thuộc; không cần stub của B/C/D. Thứ tự: CHI_NHANH → NHAN_VIEN → LICH_SU_CONG_TAC → HOA_HONG_CHI_NHANH. Hai bảng lịch sử không phụ thuộc nhau; không có vòng FK. Sau đó mới chạy B, C/D theo phân công.

```powershell
sqlcmd -S ".\SQLEXPRESS" -E -d "<CSDL_dich>" -f 65001 -b -i sql/01_tables_a.sql
```

Trong SSMS, chọn CSDL đích, mở script UTF-8 và Execute. Script tạo mới bốn bảng, sử dụng TRY/CATCH, transaction và XACT_ABORT để hoàn tác lỗi thực thi bắt được. Lỗi biên dịch cùng cấp không được TRY/CATCH bắt, vì vậy khi công cụ báo lỗi phải kiểm tra transaction của phiên. Chạy trong phiên riêng không có transaction khác; CATCH có thể rollback toàn bộ transaction của phiên.

Kiểm tra đối chiếu: 23 cột (7/6/5/5), 4 PK, 4 FK đều NO ACTION/NO ACTION, 2 UNIQUE, 7 CHECK, 0 DEFAULT constraint; nullable đúng `NHAN_VIEN.MaCNHienTai` và hai `NgayKetThuc`. Các PK/AK và PTH giữ nguyên mục 2 GĐ1.

### Kết quả kiểm tra thực tế — 21/12/2026

Môi trường kiểm tra: SQL Server 2022 Express, phiên bản `16.0.1000.6`, instance `.\SQLEXPRESS`; chạy lại sau khi đổi hai cột tiền sang BIGINT. Bảng và dữ liệu thử được tạo trong `tempdb`, trong một transaction và rollback sau kiểm tra. Script kiểm thử: [01_tables_a.test.sql](../../../sql/tests/01_tables_a.test.sql).

Chạy từ thư mục gốc repo:

```powershell
sqlcmd -S ".\SQLEXPRESS" -E -d tempdb -f 65001 -b -i sql/tests/01_tables_a.test.sql
```

| Hạng mục | Kết quả |
|---|---|
| Cú pháp, thứ tự tạo và dependency | PASS, tạo đủ bốn bảng không cần module khác |
| Metadata | PASS, đối chiếu tự động đủ 23 cột về tên, thứ tự, kiểu, kích thước, scale, IDENTITY và NULL; bốn PK có seed/increment = 1/1; hai cột tiền có precision 19; đủ 4 PK, 2 UQ, 4 FK, 7 CHECK, 0 DF; FK/CHECK bật và trusted; FK có delete/update action = NO ACTION |
| Dữ liệu hợp lệ | PASS: tên tiếng Việt, SĐT có 0 đầu, cả bốn chức vụ, lương/mức = 0, khoảng một ngày, khoảng mở, hai khoảng liền kề D/D+1; tên/SĐT trùng vẫn được chấp nhận đúng việc không thêm AK; MaCNHienTai NULL và đổi sang CN tồn tại |
| Metadata hai cột tiền | PASS: BIGINT, 8 byte, precision 19, scale 0, NOT NULL |
| Giá trị tiền hợp lệ | PASS cho cả hai cột: 0, 2.147.483.648 (vượt INT), 1.000.000.000.000.000.000 (vượt DECIMAL(18,0)) và 9.223.372.036.854.775.807 (biên trên BIGINT). Các số lớn chỉ là dữ liệu kiểm tra miền kiểu, không phải mức tiền thực tế dự kiến |
| 25 ca bị từ chối đúng lỗi | PASS: 8 ca CHECK (giờ bằng/đảo, sức chứa 0, chức vụ sai, lương âm, hai loại khoảng đảo, mức âm); 4 ca FK mồ côi; 2 ca trùng AK; 6 ca NULL ở cột bắt buộc (gồm cả hai cột tiền); 2 ca xóa cha có con; 1 ca UPDATE PK IDENTITY; 2 ca tiền vượt biên BIGINT (9.223.372.036.854.775.808) |
| Giới hạn chống chồng khoảng | LSCT và HHCN vẫn nhận khoảng chồng nếu khác ngày bắt đầu; R08/R09 được xử lý bằng nghiệp vụ và transaction tại Issue #55 theo D02 |

Phạm vi kiểm tra: DDL và các ràng buộc cấp bảng của Module A. Chưa kiểm tra tích hợp B/C/D, seed và xử lý đồng thời nghiệp vụ.
