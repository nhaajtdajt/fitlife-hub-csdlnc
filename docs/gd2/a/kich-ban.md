# GĐ2 Module A — Kịch bản Chi nhánh & Nhân sự

## 1. Phạm vi và căn cứ

Ba kịch bản thuộc bước 2.1 — [Issue #47](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/47): tính hoa hồng PT, điều chuyển PT và xem nhân viên hiện tại theo chi nhánh.

| Tài liệu | Nội dung sử dụng |
|---|---|
| [Đề bài](../../../de.md), vấn đề 5 và yêu cầu GĐ2 | Quản lý lịch sử điều chuyển để xác định chi nhánh của PT tại ngày dạy; kịch bản có đọc và ghi |
| [Phân công](../../phan-cong.md), bước 2.1 | Module A có 2–3 kịch bản, dùng hợp đồng dữ liệu với C |
| [Quy trình A GĐ1](../../gd1/a/quy-trinh.md) | QT-A03 điều chuyển, QT-A04 tra cứu nhân viên, QT-A05 đồng bộ, QT-A08 tính hoa hồng, QT-A09 nghỉ việc |
| [Thiết kế logic tổng](../../gd1/thiet-ke-tong.md) | Thuộc tính, khóa, R07–R09, R18, R21, R25 |
| [Quyết định nhóm](../../quyet-dinh.md) | #6, #11–#14 về hoa hồng, ngày công tác, điều chuyển và thuộc tính lưu sẵn; quy ước tần suất |
| [Tần suất A GĐ1](../../gd1/a/bang-tan-suat.md) | A-F04, A-F06, A-F08, A-F11 |
| [Thiết kế vật lý A](thiet-ke-vat-ly.md), [DDL #43](../../../sql/01_tables_a.sql) | PK INT IDENTITY; tiền BIGINT; MaCNHienTai nullable; khoảng ngày DATE; các FK NO ACTION |

Ngày nghiệp vụ theo Asia/Saigon. Các khoảng công tác và mức hoa hồng tính **cả hai biên**; NULL ở ngày kết thúc nghĩa là chưa xác định kết thúc. Trạng thái lịch PT: 0 = Đã đặt, 1 = Hủy, 2 = Đã hoàn thành.

Các ví dụ dưới đây là dữ liệu minh họa, không phải dữ liệu thực hoặc script seed. Bảng ví dụ chỉ trình bày các cột cần cho kịch bản; các thuộc tính bắt buộc còn lại tuân theo GĐ1/#43. Mã là số nguyên nội bộ, tên chi nhánh chỉ dùng để dễ theo dõi. Chi nhánh 1 và 2 đều tồn tại, mở cửa 06:00–22:00.

## 2. Tần suất và quy mô dự kiến

Đề bài quy định chuỗi có 12 chi nhánh và phải giải quyết sai lệch hoa hồng khi PT điều chuyển; **không quy định số lần/ngày hoặc tháng của ba nghiệp vụ này**. Các tần suất dưới đây là giả định thiết kế kế thừa hoặc phân bổ từ GĐ1, chưa phải số đo.

Mức độ tính cho toàn hệ thống: thấp < 100 lượt/ngày; trung bình từ 100 đến dưới 1.000; cao từ 1.000. Dùng 30 ngày để quy đổi trung bình tháng. **Tần suất thực hiện thấp không đồng nghĩa chi phí xử lý thấp**: một lượt báo cáo có thể phải tổng hợp nhiều buổi tập và tra lịch sử theo ngày. Phân tích chi phí cụ thể, ma trận tham chiếu và mẫu phân tích truy vấn thuộc [Issue #51](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/51); các số liệu ở đây chỉ mô tả giả định tần suất và quy mô dữ liệu.

| Kịch bản | Tần suất dự kiến toàn hệ thống | Mức độ | Căn cứ và cách tính |
|---|---|---|---|
| KB-A1 | Khoảng 2 lượt xem/tháng/chi nhánh × 12 = 24 lượt/tháng, trung bình 0,8 lượt/ngày | Thấp, đọc tổng hợp | A-F11 tự đặt tần suất theo nhu cầu xem/đối chiếu báo cáo tháng. Các lượt lọc riêng một PT được tính trong cùng nhóm lượt xem, không cộng thêm một định mức độc lập. Có thể dồn vào thời điểm tổng hợp tháng |
| KB-A2 | Dùng mức dự trù tối đa khoảng 10 lượt điều chuyển PT/tháng trong tổng khoảng 10 lượt điều chuyển nhân viên/tháng, tương đương không quá khoảng 0,33 lượt/ngày theo giả định | Thấp, đọc + ghi | A-F06 và bảng giả định chung lấy khoảng 1,5% × 700 nhân viên ≈ 10 lượt/tháng cho mọi chức vụ. Chưa có tỷ lệ riêng của PT; dùng toàn bộ mức này làm mức dự trù cho kịch bản PT, không khẳng định thực tế có 10 PT chuyển/tháng. Đây không phải giới hạn nghiệp vụ |
| KB-A3 | Khoảng 120 lượt xem danh sách/ngày toàn hệ thống | Trung bình, đọc | Giả định phân bổ cho bước 2.1: 12 chi nhánh × 10 lượt xem/ngày. Nằm trong khoảng 200 lượt tra cứu nhân viên hiện tại/ngày của A-F04; khoảng 80 lượt còn lại dành cho tra cứu theo mã/tên/chức vụ. Phân bổ này là giả định, không phải quan sát thực tế |

Khoảng 700 nhân viên, 520 PT và 2.700 lịch PT Đã hoàn thành/ngày là giả định chung GĐ1. Với tháng quy đổi 30 ngày, có khoảng 81.000 buổi hoàn thành toàn hệ thống; đây là quy mô đầu vào báo cáo KB-A1 trước lọc, không phải số dòng chắc chắn phải đọc trong mọi lần xem. Báo cáo lọc một chi nhánh/PT chỉ lấy phần dữ liệu liên quan. Số lượt điều chuyển không phải số dòng ghi: một lần thành công đóng một giai đoạn và mở một giai đoạn mới.

KB-A3 là một phần của A-F04, KB-A2 là một phần của A-F06. Không cộng chúng lần nữa vào tần suất GĐ1. Job đồng bộ A-F08 dự kiến một lần/ngày cho khoảng 700 nhân viên là nghiệp vụ riêng, không tính thành lượt đọc hay lượt ghi của KB-A3.

## 3. KB-A1 — Tính hoa hồng tháng cho PT chuyển chi nhánh giữa tháng

### 3.1. Đặc tả

| Thành phần | Nội dung |
|---|---|
| Actor | Kế toán; quản lý chi nhánh chỉ xem chi nhánh mình theo QT-A08 |
| Mục tiêu | Xác định đúng chi nhánh công tác và mức hoa hồng tại ngày của từng buổi PT, tổng hợp theo PT và chi nhánh |
| Điều kiện thực hiện | Có lịch PT trong kỳ và dữ liệu công tác/mức hoa hồng tương ứng. Luồng bình thường có đúng một giai đoạn công tác và một khoảng mức bao phủ mỗi ngày tập; các trường hợp thiếu hoặc chồng khoảng được tách thành bất thường |
| Input | Tháng/năm cần xem; có thể lọc MaNV của PT hoặc MaCN theo QT-A08 |
| Output | Theo PT và chi nhánh: số buổi hợp lệ, số tiền hoa hồng; chi tiết mức áp dụng khi cần đối chiếu; danh sách buổi bất thường. Có bất thường thì báo cáo phải ghi **chưa đầy đủ**, tiền các buổi hợp lệ là **kết quả một phần**, không phải tổng hoa hồng cuối cùng. Kết quả tạm tính nếu kỳ chưa kết thúc hoặc còn lịch Đã đặt đã qua giờ |
| Loại thao tác | Đọc tổng hợp; không ghi kết quả chốt tháng, không cập nhật lịch PT |
| Tần suất | Khoảng 24 lượt xem/tháng toàn hệ thống theo A-F11; trường hợp PT điều chuyển là một tình huống trong các lượt xem này |

### 3.2. Luồng xử lý

1. Actor chọn tháng và bộ lọc chi nhánh/PT.
2. Lấy các lịch có NgayTap thuộc tháng, TrangThai = 2. Mỗi MaLH được tính tối đa một lần. Xác định thêm có lịch TrangThai = 0 đã qua giờ trong phạm vi báo cáo để ghi nhận kết quả tạm tính theo QT-A08.
3. Với mỗi buổi hoàn thành, tra NHAN_VIEN để kiểm tra ChucVu = PT; tra LICH_SU_CONG_TAC theo MaNV và NgayTap. Phải có đúng một giai đoạn bao phủ, MaCN của giai đoạn phải trùng MaCN của lịch.
4. Tra HOA_HONG_CHI_NHANH theo chi nhánh của giai đoạn đó và NgayTap. Phải có đúng một khoảng mức bao phủ ngày tập.
5. Gắn số tiền MucHoaHongMoiBuoi cho từng buổi hợp lệ. Không dùng MaCNHienTai hoặc mức hoa hồng hiện tại để áp ngược cho buổi quá khứ.
6. Cộng tiền từng buổi và nhóm theo PT, chi nhánh. Nếu đổi mức trong tháng, giữ chi tiết các mức để giải thích tổng tiền, không lấy toàn bộ số buổi nhân một mức duy nhất.
7. Trả kết quả và danh sách bất thường. Nếu có ít nhất một buổi bất thường trong phạm vi bộ lọc, đánh dấu toàn bộ báo cáo trong phạm vi đó là **chưa đầy đủ**, ghi số buổi hợp lệ/bất thường và gắn nhãn **kết quả một phần** cho tiền cộng được; không trình bày số này là tổng hoa hồng cuối cùng. Trạng thái **tạm tính** do kỳ chưa kết thúc hoặc lịch chưa được xử lý là thông tin riêng và có thể đồng thời với chưa đầy đủ. Không lưu bảng chốt kỳ.

### 3.3. Bảng liên quan và ràng buộc

| Bảng | Thao tác | Dữ liệu sử dụng |
|---|---|---|
| CHI_NHANH | Đọc | MaCN, TenCN để lọc/hiển thị chi nhánh |
| NHAN_VIEN | Đọc | MaNV, HoTen, ChucVu; MaCNHienTai không dùng để xác định chi nhánh quá khứ |
| LICH_SU_CONG_TAC | Đọc | MaNV, MaCN, NgayBatDau, NgayKetThuc |
| HOA_HONG_CHI_NHANH | Đọc | MaCN, NgayBatDau, NgayKetThuc, MucHoaHongMoiBuoi |
| LICH_HEN_PT (C) | Đọc | MaLH, MaNV, MaCN, NgayTap, ThoiGianBatDau, TrangThai |

R08/R09 yêu cầu các khoảng không chồng; R18 yêu cầu PT đúng chức vụ và chi nhánh tại ngày dạy. Lịch tháng đã qua không sửa/xóa theo R21. Quyết định #6/#11 tính hoa hồng cho mọi buổi Đã hoàn thành, gồm cả trường hợp hội viên không đến nhưng không hủy đúng hạn. Không cộng lương cơ bản vào báo cáo hoa hồng.

| Trường hợp | Kết quả theo kịch bản |
|---|---|
| Lịch Hủy | Không tính hoa hồng |
| Lịch Đã đặt | Chưa tính hoa hồng; nếu đã qua giờ thì báo cáo tạm tính, không tự đổi trạng thái trong A |
| Không có giai đoạn công tác, có nhiều giai đoạn bao phủ, sai chi nhánh hoặc nhân viên không phải PT | Đưa vào danh sách bất thường; không tự chọn một giai đoạn để tính; báo cáo chưa đầy đủ |
| Không có mức hoa hồng hoặc có nhiều khoảng mức bao phủ | Đưa vào danh sách bất thường; không dùng 0 hay mức hiện tại thay thế; báo cáo chưa đầy đủ |
| Không có buổi hoàn thành thuộc phạm vi bộ lọc | Trả bảng kết quả rỗng |
| Có buổi hoàn thành nhưng tất cả đều bất thường | Trả danh sách bất thường và báo cáo chưa đầy đủ, không diễn giải phần tiền hợp lệ rỗng thành tổng hoa hồng cuối cùng bằng 0 |

### 3.4. Ví dụ dữ liệu và kết quả

Input: xem tháng 10/2026 cho MaNV = 101 vào ngày 05/11/2026, không lọc chi nhánh. NHAN_VIEN có HoTen = Nguyễn Minh An, ChucVu = PT, MaCNHienTai = 2, LuongCoBan = 12.000.000 đồng. Trong phạm vi ví dụ không còn lịch Đã đặt đã qua giờ.

Lịch sử công tác của PT 101:

| MaLSCT | MaNV | MaCN | NgayBatDau | NgayKetThuc |
|---|---|---|---|---|
| 1001 | 101 | 1 | 2026-09-01 | 2026-10-15 |
| 1002 | 101 | 2 | 2026-10-16 | NULL |

Các khoảng mức hoa hồng:

| MaHHCN | MaCN | NgayBatDau | NgayKetThuc | MucHoaHongMoiBuoi (đồng) |
|---|---|---|---|---|
| 201 | 1 | 2026-09-01 | NULL | 100.000 |
| 202 | 2 | 2026-09-01 | 2026-10-20 | 120.000 |
| 203 | 2 | 2026-10-21 | NULL | 150.000 |

Lịch PT của 101; mỗi buổi bắt đầu 18:00 và kéo dài một giờ:

| MaLH | MaNV | MaCN | NgayTap | TrangThai | Tiền được tính (đồng) |
|---|---|---|---|---|---|
| 501 | 101 | 1 | 2026-10-10 | 2 — Đã hoàn thành | 100.000 |
| 502 | 101 | 1 | 2026-10-15 | 2 — Đã hoàn thành | 100.000 |
| 503 | 101 | 2 | 2026-10-16 | 2 — Đã hoàn thành | 120.000 |
| 504 | 101 | 2 | 2026-10-21 | 2 — Đã hoàn thành | 150.000 |
| 505 | 101 | 2 | 2026-10-25 | 2 — Đã hoàn thành, hội viên không đến | 150.000 |
| 506 | 101 | 2 | 2026-10-26 | 1 — Hủy | Không tính |

Kết quả theo PT/chi nhánh:

| MaNV | MaCN | Số buổi | Chi tiết mức | Hoa hồng (đồng) |
|---|---|---|---|---|
| 101 | 1 | 2 | 2 × 100.000 | 200.000 |
| 101 | 2 | 3 | 1 × 120.000 + 2 × 150.000 | 420.000 |

Tổng của PT 101: 5 buổi, 620.000 đồng; danh sách bất thường rỗng. Ngày 15 vẫn thuộc chi nhánh 1, ngày 16 thuộc chi nhánh 2. Dù MaCNHienTai = 2 ở thời điểm xem, hai buổi tại chi nhánh 1 vẫn được tính cho chi nhánh 1. Nếu lọc MaCN = 2 thì chỉ trả dòng 420.000 đồng.

Tình huống dữ liệu lỗi riêng: bỏ khoảng mức 203 nhưng giữ lịch 504/505. Hai buổi này phải vào danh sách bất thường, không nhận mức 120.000 của khoảng đã kết thúc và không mặc định 0 đồng. Với cùng input không lọc chi nhánh, output là:

| MaNV | MaCN | Số buổi hợp lệ | Số buổi bất thường | Tiền từ buổi hợp lệ (đồng) |
|---|---|---|---|---|
| 101 | 1 | 2 | 0 | 200.000 |
| 101 | 2 | 1 | 2 (MaLH 504, 505 thiếu mức) | 120.000 |

Báo cáo ghi **chưa đầy đủ: 3 buổi hợp lệ, 2 buổi bất thường; kết quả một phần 320.000 đồng**. Không gọi 320.000 đồng là tổng hoa hồng tháng của PT 101. Kỳ đã kết thúc và không còn lịch Đã đặt đã qua giờ vẫn không làm báo cáo này trở thành đầy đủ. Nếu chỉ lọc MaCN = 2, báo cáo vẫn chưa đầy đủ và kết quả một phần là 120.000 đồng. Sau khi dữ liệu đáp ứng các ràng buộc và báo cáo được tính lại, mới có cơ sở trình bày tổng cho phạm vi đó; kịch bản đọc báo cáo không tự sửa dữ liệu.

## 4. KB-A2 — Điều chuyển PT sang chi nhánh khác

### 4.1. Đặc tả

| Thành phần | Nội dung |
|---|---|
| Actor | Quản lý nhân sự |
| Mục tiêu | Chuyển PT sang chi nhánh mới từ ngày hôm sau, giữ lịch sử và không làm lịch PT đã đặt mất tính hợp lệ |
| Điều kiện thực hiện | PT tồn tại, ChucVu = PT, có đúng một giai đoạn công tác bao phủ hôm nay, chưa có thay đổi chờ hiệu lực; chi nhánh đích tồn tại và khác chi nhánh đang công tác |
| Input | MaNV, MaCN đích; ngày gửi D do hệ thống xác định theo Asia/Saigon, không nhập ngày hồi tố |
| Output | Thành công: chi nhánh cũ/mới, ngày hiệu lực D+1, lịch sử sau điều chuyển. Từ chối: lý do và danh sách lịch vướng gồm MaLH, ngày/giờ, MaCN nếu có |
| Loại thao tác | Đọc kiểm tra + ghi nguyên tử hai thay đổi trong LICH_SU_CONG_TAC |
| Tần suất | Mức dự trù khoảng 10 lượt/tháng cho PT, nằm trong tổng khoảng 10 lượt điều chuyển nhân viên/tháng của A-F06; chưa có tỷ lệ PT riêng |

### 4.2. Luồng xử lý

1. Quản lý nhân sự chọn PT và chi nhánh đích.
2. Hệ thống xác định ngày gửi D, ngày hiệu lực D+1; kiểm tra PT, chi nhánh đích và trạng thái chờ hiệu lực.
3. Tra lịch sử bao phủ D để lấy chi nhánh đang công tác. Chi nhánh này phải khác chi nhánh đích; không dùng riêng MaCNHienTai để quyết định nếu bản lưu sẵn chưa đồng bộ.
4. Tìm lịch của PT có TrangThai = 0 và NgayTap từ D+1 trở đi. Nếu có lịch không hợp lệ tại vị trí mới, từ chối toàn bộ và trả danh sách lịch vướng.
5. Nếu đủ điều kiện, trong cùng transaction: đặt NgayKetThuc của giai đoạn cũ = D; tạo giai đoạn mới tại chi nhánh đích, NgayBatDau = D+1, NgayKetThuc = NULL.
6. Hai thay đổi chỉ được ghi nhận cùng nhau. Khi có lỗi, hoàn tác toàn bộ; khi có yêu cầu đồng thời hoặc đặt lịch đồng thời với điều chuyển, kiểm tra trên trạng thái nhất quán để không chấp nhận kết quả trái R08/R18. Cơ chế thực thi thuộc #55.
7. Trả ngày hiệu lực. Không đổi MaCNHienTai ngay trong D; QT-A05 đồng bộ từ D+1 ở giai đoạn triển khai job sau.

### 4.3. Bảng liên quan và ràng buộc

| Bảng | Thao tác | Vai trò |
|---|---|---|
| CHI_NHANH | Đọc | Kiểm tra chi nhánh đích, hiển thị chi nhánh cũ/mới |
| NHAN_VIEN | Đọc | Mã PT, chức vụ, thông tin hồ sơ; không đổi chức vụ/lương hoặc MaCNHienTai trong yêu cầu điều chuyển |
| LICH_SU_CONG_TAC | Đọc + ghi | Xác định giai đoạn hiện tại, kiểm tra thay đổi chờ hiệu lực; cập nhật một dòng cũ và thêm một dòng mới |
| LICH_HEN_PT (C) | Đọc | Kiểm tra lịch Đã đặt từ ngày hiệu lực trở đi; không hủy/sửa lịch |

R08 cấm chồng giai đoạn; ngày D và D+1 không được trùng biên. R18 yêu cầu lịch PT khớp chi nhánh công tác. Chức vụ cố định, không xóa lịch sử và không đổi giữa ngày theo quyết định #12/#13. R25 yêu cầu giữ đúng lịch sử để hóa đơn quá khứ vẫn khớp chi nhánh ngày lập; điều chuyển chỉ từ ngày mai, không viết lại lịch sử đã phát sinh. Mọi FK giữ NO ACTION; điều chuyển không phải xóa nhân viên hay chi nhánh.

| Ngoại lệ | Xử lý |
|---|---|
| PT không tồn tại, không phải chức vụ PT hoặc không còn công tác | Từ chối |
| Chi nhánh đích không tồn tại hoặc trùng chi nhánh công tác | Từ chối |
| Không có/nhiều giai đoạn bao phủ D hoặc đã có thay đổi chờ hiệu lực | Từ chối, không tự chọn giai đoạn |
| Còn lịch Đã đặt không phù hợp từ D+1 | Từ chối; không tự hủy, đổi PT hay đổi chi nhánh lịch. Việc hủy lịch phải theo quy trình C và điều kiện hủy đúng hạn |
| Hai yêu cầu điều chuyển cùng PT hoặc đặt lịch đồng thời | Chỉ chấp nhận các thao tác giữ đúng điều kiện nghiệp vụ sau kiểm tra lại; không để cả hai ghi dựa trên trạng thái cũ |
| Một trong hai thay đổi lịch sử lỗi | Hoàn tác cả hai thay đổi |

### 4.4. Ví dụ dữ liệu trước/sau

Input: MaNV = 101, MaCN đích = 2; gửi ngày 15/10/2026. Trước yêu cầu, NHAN_VIEN có ChucVu = PT, MaCNHienTai = 1, LuongCoBan = 12.000.000 đồng. Chi nhánh 1 và 2 tồn tại; chưa có thay đổi chờ hiệu lực. Không có lịch Đã đặt của 101 từ 16/10/2026 trở đi tại thời điểm xử lý yêu cầu thành công.

Trước:

| MaLSCT | MaNV | MaCN | NgayBatDau | NgayKetThuc |
|---|---|---|---|---|
| 1001 | 101 | 1 | 2026-09-01 | NULL |

Sau khi transaction thành công trong ngày 15/10:

| MaLSCT | MaNV | MaCN | NgayBatDau | NgayKetThuc |
|---|---|---|---|---|
| 1001 | 101 | 1 | 2026-09-01 | 2026-10-15 |
| 1002 | 101 | 2 | 2026-10-16 | NULL |

MaLSCT = 1002 là mã tự sinh minh họa, không yêu cầu mã phải liên tiếp. Output: PT 101 chuyển từ chi nhánh 1 sang 2, có hiệu lực 16/10/2026. MaCNHienTai vẫn = 1 trong ngày 15; sau đồng bộ ngày 16 mới = 2. Không có dòng nào trong HOA_HONG_CHI_NHANH hoặc LICH_HEN_PT bị ghi bởi kịch bản này. Các buổi 503–506 của KB-A1 phát sinh sau lần điều chuyển này qua nghiệp vụ C.

Nhánh bị từ chối, dùng trạng thái trước điều chuyển độc lập với ví dụ thành công: có lịch MaLH = 507, MaNV = 101, MaCN = 1, NgayTap = 17/10/2026, ThoiGianBatDau = 18:00, TrangThai = 0. Yêu cầu chuyển sang chi nhánh 2 phải bị từ chối và trả lịch 507 với lý do chi nhánh lịch khác vị trí mới; dòng 1001 vẫn kết thúc NULL, không tạo 1002, MaCNHienTai vẫn = 1.

## 5. KB-A3 — Xem danh sách nhân viên hiện tại của chi nhánh

### 5.1. Đặc tả

| Thành phần | Nội dung |
|---|---|
| Actor | Quản lý nhân sự hoặc quản lý chi nhánh, theo phạm vi tra cứu nhân sự của GĐ1 |
| Mục tiêu | Xem nhân viên đang thuộc chi nhánh hôm nay; làm cơ sở đánh giá việc lưu sẵn MaCNHienTai so với tra lịch sử theo ngày |
| Điều kiện thực hiện | Chi nhánh tồn tại; MaCNHienTai đã được đồng bộ cho ngày hiện tại theo R07/QT-A05 trong luồng bình thường |
| Input | MaCN cần xem; ngày hiện tại theo Asia/Saigon do hệ thống xác định. Không thêm chức năng tra danh sách tại ngày quá khứ |
| Output | Danh sách MaNV, HoTen, SDT, ChucVu, MaCNHienTai cùng tên chi nhánh; không có nhân viên phù hợp thì danh sách rỗng |
| Loại thao tác | Đọc; không cập nhật MaCNHienTai và không kích hoạt job trong lượt xem |
| Tần suất | Khoảng 120 lượt/ngày toàn hệ thống, giả định 12 chi nhánh × 10 lượt/ngày, là một phần của 200 lượt/ngày A-F04 |

### 5.2. Luồng xử lý

1. Actor chọn chi nhánh cần xem.
2. Kiểm tra chi nhánh tồn tại, lấy tên chi nhánh để hiển thị.
3. Đọc NHAN_VIEN có MaCNHienTai bằng MaCN đã chọn. Không lọc riêng PT vì đây là danh sách mọi chức vụ của chi nhánh.
4. Trả các thông tin trong output. Nhân viên có MaCNHienTai NULL không thuộc danh sách chi nhánh nào.

### 5.3. Bảng liên quan và ràng buộc

| Bảng | Thao tác | Vai trò |
|---|---|---|
| NHAN_VIEN | Đọc trong luồng xem | Lọc MaCNHienTai, lấy thông tin nhân viên và chức vụ |
| CHI_NHANH | Đọc trong luồng xem | Kiểm tra MaCN và hiển thị TenCN |
| LICH_SU_CONG_TAC | Đọc trong phương án đối chiếu khi đánh giá | Xác định danh sách theo giai đoạn bao phủ hôm nay; không cần đọc trong luồng xem dựa trên MaCNHienTai đã đồng bộ |

R07 yêu cầu bản lưu sẵn khớp lịch sử sau đồng bộ đầu ngày; R08 bảo đảm mỗi nhân viên có tối đa một chi nhánh công tác tại một ngày. Thay đổi gửi D chỉ có hiệu lực D+1. Nhân viên đã nghỉ có MaCNHienTai NULL sau đồng bộ; vẫn giữ hồ sơ và lịch sử.

Chi nhánh không tồn tại trả thông báo không tìm thấy chi nhánh; chi nhánh tồn tại nhưng chưa có nhân viên trả danh sách rỗng. Hai trường hợp không đồng nhất.

Nếu job trễ hoặc dữ liệu lưu sẵn sai, kết quả lọc MaCNHienTai có thể không phản ánh đúng ngày hiện tại. Luồng đọc này không tự phát hiện được job đã chạy hay tự sửa dữ liệu, vì schema không có thông tin theo dõi lần đồng bộ. Khi đánh giá, đối chiếu với lịch sử để chỉ ra chênh lệch; không xem kết quả cũ là dữ liệu hiện tại đúng. Các nghiệp vụ cần vị trí chính xác như điều chuyển, đặt lịch và tính hoa hồng phải tra lịch sử theo GĐ1.

Yêu cầu cho giai đoạn triển khai scheduled job sau:

- Theo dõi ngày nghiệp vụ cần đồng bộ, trạng thái và kết quả mỗi lần chạy để phân biệt hoàn thành, thất bại hoặc chưa chạy/đang trễ.
- Phát hiện lỗi thực thi hoặc đồng bộ thất bại; cung cấp thông tin lỗi cho việc xử lý, không coi bản lưu sẵn là đã cập nhật thành công khi job lỗi.
- Có khả năng chạy lại sau khi xử lý nguyên nhân lỗi, tính lại MaCNHienTai từ lịch sử theo ngày nghiệp vụ áp dụng. Chạy lại cùng ngày trên cùng dữ liệu phải cho cùng kết quả theo QT-A05.
- Nếu gặp nhiều giai đoạn bao phủ cùng ngày, báo dữ liệu bất thường và xử lý nguyên nhân trước khi chạy lại; không tự chọn một giai đoạn để che lỗi R08.

Đây là yêu cầu vận hành cho giai đoạn sau, không thêm bảng/cột theo dõi, không chọn cơ chế lưu trạng thái, không triển khai job hoặc cơ chế fallback trong Issue #47. Luồng xem danh sách vẫn chỉ đọc.

### 5.4. Ví dụ dữ liệu và kết quả

Dùng lịch sử của PT 101 sau điều chuyển trong KB-A2. Bổ sung ba nhân viên minh họa:

| MaNV | HoTen | ChucVu | MaCN công tác | NgayBatDau | NgayKetThuc |
|---|---|---|---|---|---|
| 102 | Trần Bình | PT | 1 | 2026-09-01 | 2026-10-15 |
| 103 | Lê Chi | Lễ tân | 1 | 2026-09-01 | NULL |
| 104 | Phạm Dũng | Nhân viên bán hàng | 2 | 2026-09-01 | NULL |

Nhân viên 102 nghỉ việc từ 16/10 theo QT-A09; việc nghỉ đã được ghi riêng và không thuộc thao tác ghi của KB-A3. SĐT minh họa lần lượt cho 101–104: 0900000101, 0900000102, 0900000103, 0900000104.

| Thời điểm xem | MaCNHienTai của 101 / 102 / 103 / 104 | Input | Danh sách MaNV kỳ vọng |
|---|---|---|---|
| Ngày 15/10, sau khi gửi điều chuyển 101 nhưng chưa đến ngày hiệu lực | 1 / 1 / 1 / 2 | MaCN = 1 | 101, 102, 103 |
| Ngày 16/10, sau đồng bộ đầu ngày | 2 / NULL / 1 / 2 | MaCN = 1 | 103 |
| Ngày 16/10, sau đồng bộ đầu ngày | 2 / NULL / 1 / 2 | MaCN = 2 | 101, 104 |

Ví dụ output ngày 16/10 cho MaCN = 2:

| MaNV | HoTen | SDT | ChucVu | MaCNHienTai | TenCN |
|---|---|---|---|---|---|
| 101 | Nguyễn Minh An | 0900000101 | PT | 2 | Chi nhánh 2 |
| 104 | Phạm Dũng | 0900000104 | Nhân viên bán hàng | 2 | Chi nhánh 2 |

Trường hợp đối chiếu khi job ngày 16/10 chưa chạy: MaCNHienTai vẫn là 1 / 1 / 1 / 2. Đọc bản lưu sẵn tại chi nhánh 1 cho 101, 102, 103, trong khi lịch sử ngày 16 chỉ cho 103; chi nhánh 2 đọc bản lưu sẵn chỉ có 104, trong khi lịch sử cho 101, 104. Chênh lệch thể hiện yêu cầu duy trì tính đúng của thuộc tính suy diễn, không phải quy tắc cho phép PT tiếp tục thuộc chi nhánh cũ. Nếu job thất bại và dữ liệu vẫn ở trạng thái này, giai đoạn triển khai sau cần phát hiện thất bại và cho chạy lại; khi chạy lại thành công ngày 16/10, kết quả phải trở về 2 / NULL / 1 / 2 như bảng trên.

### 5.5. Nội dung đánh giá thuộc tính suy diễn ở bước sau

Hai cách đọc phải cho cùng tập MaNV tại cùng ngày, trên cùng trạng thái dữ liệu sau đồng bộ: (1) lọc MaCNHienTai và (2) tìm giai đoạn công tác bao phủ ngày hiện tại. Dùng các mốc trước/sau điều chuyển và nghỉ việc ở ví dụ trên để đối chiếu tính đúng. Phân tích chi phí truy vấn cụ thể của hai cách đọc thuộc [Issue #51](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/51).

Lưu sẵn giảm nhu cầu xác định khoảng công tác trong mỗi lượt xem, nhưng phát sinh trách nhiệm đồng bộ hằng ngày và nguy cơ dữ liệu cũ khi job trễ. Với giả định khoảng 700 nhân viên, không kết luận sẵn có cải thiện hiệu năng đáng kể. Issue #51 phân tích tham chiếu và chi phí truy vấn; lựa chọn giải pháp và đo đạc thuộc các bước sau nữa. Issue #47 chỉ xác định tình huống và kết quả nghiệp vụ cần quan sát.

## 6. Quan hệ giữa ba kịch bản

KB-A2 tạo lịch sử điều chuyển; KB-A3 phản ánh vị trí hiện tại sau thời điểm hiệu lực và đồng bộ; KB-A1 dùng chính lịch sử đó để phân bổ hoa hồng buổi quá khứ. Dữ liệu lịch PT từ C là đầu vào đọc của KB-A1 và KB-A2; A không ghi lịch hoặc xử lý hủy/hoàn thành thay C. Thông tin gói/hội viên hợp lệ của lịch do nghiệp vụ B/C bảo đảm, không phát sinh bước mua gói hay thanh toán trong ba kịch bản A.

Trong bước 2.1, các luồng transaction, đồng bộ và đối chiếu chỉ là đặc tả hành vi. Việc chống chồng khoảng/đồng thời thuộc #55, job đồng bộ triển khai sau; không có SQL, chỉ mục, trigger, stored procedure hoặc kết quả benchmark trong tài liệu này.
