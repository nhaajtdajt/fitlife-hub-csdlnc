# Module A — Mẫu phân tích truy vấn baseline

## 1. Căn cứ và quy ước

Bước 2.2 — [Issue #51](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/51). Nguồn: [đề bài](../../../de.md), [phân công và hợp đồng A–C](../../phan-cong.md), [quyết định nhóm](../../quyet-dinh.md), [logic GĐ1](../../gd1/thiet-ke-tong.md), [quy trình A](../../gd1/a/quy-trinh.md), [thiết kế vật lý #43](thiet-ke-vat-ly.md), [DDL A](../../../sql/01_tables_a.sql) và [kịch bản #47](kich-ban.md). Tần suất/quy mô và ma trận R/W nằm tại [ma-tran-tham-chieu.md](ma-tran-tham-chieu.md).

SQL dưới đây là baseline minh họa để phân tích, chưa phải script triển khai. Phạm vi và kết quả thực thi kiểm thử được ghi tại mục 7. Không triển khai index, trigger, stored procedure, scheduler hoặc benchmark. Không thay đổi kiểu tiền BIGINT trong bảng; chuyển kiểu biểu thức tổng tiền chỉ nhằm tránh SUM(BIGINT) tràn trong miền tổng hợp, không phải đổi schema.

Các tham số được caller cấp đúng kiểu; ví dụ ngày/giờ là giờ nghiệp vụ Asia/Saigon, không mặc định lấy ngày hệ điều hành SQL Server. Tất cả ngày công tác/mức đều gồm hai biên. Khoảng lọc tháng dùng `[đầu tháng, đầu tháng kế tiếp)` để không phụ thuộc số ngày tháng; đây là khoảng **lọc kỳ**, không thay chính sách biên của lịch sử.

| Nhóm | Tham số |
|---|---|
| A1 | @TuNgay DATE: đầu tháng; @DenNgay DATE: đầu tháng sau; @MaNV INT NULL, @MaCN INT NULL: bộ lọc; @ThoiDiem DATETIME2(0): thời điểm nghiệp vụ của một lần báo cáo |
| A2 | @MaNV INT, @MaCNDich INT; @D DATE là hôm nay; @D1 DATE = DATEADD(day,1,@D); @MaLSCT INT, @MaCNCu INT, @NgayBatDauCu DATE lấy từ đúng một giai đoạn hiện tại sau kiểm tra |
| A3 / J | @MaCN INT: CN cần xem; @D DATE: hôm nay theo nghiệp vụ, dùng chung khi đối chiếu hoặc đồng bộ |

Ví dụ A1: @TuNgay = '20261001', @DenNgay = '20261101', @MaNV = 101, @MaCN = NULL, @ThoiDiem = '2026-11-05T09:00:00'. Ví dụ A2: @D = '20261015', @D1 = '20261016', @MaNV = 101, @MaCNDich = 2. Các tham số không phải cột mới.

Trước báo cáo/lượt xem cần kiểm tra CN tồn tại nếu có bộ lọc CN; Q-A3.0 minh họa truy vấn đó. Giới hạn quản lý CN chỉ xem CN mình theo QT-A08 được áp dụng ở caller/đường truy cập, không coi tham số NULL là cách bỏ kiểm soát quyền. Bộ lọc A1 theo MaCN **được ghi trên lịch**; buổi sai chi nhánh trong phạm vi này phải xuất hiện ở danh sách bất thường, không bị INNER JOIN loại mất. Khi cần tìm sai lệch toàn hệ thống, dùng phạm vi không lọc CN trong quyền của kế toán.

## 2. KB-A1 — Báo cáo hoa hồng

### 2.1. Q-A1.1 — Phân loại một dòng cho mỗi buổi hoàn thành

**Mục đích:** tra lịch sử công tác và mức tại NgayTap; giữ lại buổi thiếu/chồng khoảng hoặc sai chi nhánh. Không dùng MaCNHienTai và không coi UNIQUE ngày bắt đầu là đủ chống chồng khoảng.

| Thành phần | Phân tích |
|---|---|
| Bảng/cột đọc | LICH_HEN_PT: MaLH, MaNV, MaCN, NgayTap, ThoiGianBatDau, TrangThai; NHAN_VIEN: MaNV, HoTen, ChucVu; CHI_NHANH: MaCN, TenCN; LSCT: MaNV, MaCN, ngày đầu/cuối; HHCN: MaCN, ngày đầu/cuối, MucHoaHongMoiBuoi |
| JOIN / WHERE | Lọc lịch trạng thái 2, tháng và bộ lọc tùy chọn; LEFT JOIN PK NV/CN; APPLY đếm toàn bộ khoảng bao phủ theo MaNV, sau đó khoảng mức của CN công tác duy nhất |
| Output | Một dòng/MaLH, số giai đoạn, số khoảng mức, lý do bất thường hoặc hợp lệ, tiền chỉ khi hợp lệ |
| Tần suất / quy mô | 24 báo cáo/tháng; M_f buổi sau lọc, toàn hệ thống khoảng 81.000/tháng giả định; ví dụ #47 có 5 buổi hoàn thành |
| Ràng buộc | R02, R08, R09, R18, R21; quyết định #6/#11/#14; tiền không âm theo #43 |

Khối CTE dùng chung cho Q-A1.1 và Q-A1.2. Ghép **khối này với đúng một câu kết thúc** ở dưới thành một câu lệnh SQL; CTE chỉ có hiệu lực trong câu lệnh đó.

```sql
;WITH Nguon AS
(
    SELECT l.MaLH, l.MaNV, l.MaCN, l.NgayTap, l.ThoiGianBatDau,
           n.HoTen, n.ChucVu, n.MaNV AS MaNVTimThay,
           cn.TenCN, cn.MaCN AS MaCNTimThay,
           g.SoGiaiDoan, g.MaCNCongTac,
           h.SoKhoangMuc, h.MucHoaHongMoiBuoi
    FROM dbo.LICH_HEN_PT AS l
    LEFT JOIN dbo.NHAN_VIEN AS n ON n.MaNV = l.MaNV
    LEFT JOIN dbo.CHI_NHANH AS cn ON cn.MaCN = l.MaCN
    OUTER APPLY
    (
        SELECT COUNT_BIG(*) AS SoGiaiDoan, MIN(s.MaCN) AS MaCNCongTac
        FROM dbo.LICH_SU_CONG_TAC AS s
        WHERE s.MaNV = l.MaNV
          AND s.NgayBatDau <= l.NgayTap
          AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc >= l.NgayTap)
    ) AS g
    OUTER APPLY
    (
        SELECT COUNT_BIG(*) AS SoKhoangMuc,
               MIN(hh.MucHoaHongMoiBuoi) AS MucHoaHongMoiBuoi
        FROM dbo.HOA_HONG_CHI_NHANH AS hh
        WHERE g.SoGiaiDoan = 1
          AND hh.MaCN = g.MaCNCongTac
          AND hh.NgayBatDau <= l.NgayTap
          AND (hh.NgayKetThuc IS NULL OR hh.NgayKetThuc >= l.NgayTap)
    ) AS h
    WHERE l.TrangThai = 2
      AND l.NgayTap >= @TuNgay AND l.NgayTap < @DenNgay
      AND (@MaNV IS NULL OR l.MaNV = @MaNV)
      AND (@MaCN IS NULL OR l.MaCN = @MaCN)
), DanhGia AS
(
    SELECT *,
           CASE
             WHEN MaNVTimThay IS NULL THEN N'Thiếu nhân viên'
             WHEN ChucVu <> N'PT' THEN N'Nhân viên không phải PT'
             WHEN MaCNTimThay IS NULL THEN N'Thiếu chi nhánh của lịch'
             WHEN SoGiaiDoan = 0 THEN N'Thiếu giai đoạn công tác'
             WHEN SoGiaiDoan > 1 THEN N'Chồng giai đoạn công tác'
             WHEN MaCNCongTac <> MaCN THEN N'Sai chi nhánh'
             WHEN SoKhoangMuc = 0 THEN N'Thiếu mức hoa hồng'
             WHEN SoKhoangMuc > 1 THEN N'Chồng khoảng mức hoa hồng'
             ELSE NULL
           END AS LyDoBatThuong
    FROM Nguon
), PhanLoai AS
(
    SELECT *,
           CASE WHEN LyDoBatThuong IS NULL
                THEN CONVERT(DECIMAL(38,0), MucHoaHongMoiBuoi)
                ELSE NULL END AS TienHopLe
    FROM DanhGia
)
```

Câu kết thúc Q-A1.1:

```sql
SELECT MaLH, MaNV, HoTen, MaCN, TenCN, NgayTap, ThoiGianBatDau,
       SoGiaiDoan, MaCNCongTac, SoKhoangMuc,
       LyDoBatThuong, TienHopLe
FROM PhanLoai
ORDER BY MaNV, MaCN, NgayTap, ThoiGianBatDau, MaLH;
```

Hai aggregate trong APPLY trả một hàng đếm cho mỗi lịch, kể cả không có khoảng khớp. LEFT JOIN tới PK không nhân dòng. Vì vậy số dòng PhanLoai bằng số lịch nguồn, thay vì tích số khoảng công tác × số khoảng mức. MIN chỉ lấy giá trị đại diện để kiểm tra; **chỉ dùng tiền khi số khoảng đúng bằng 1 và mọi điều kiện hợp lệ**. Không dùng TOP 1, DISTINCT hoặc SUM(DISTINCT tiền) để che khoảng chồng; nhiều buổi có mức tiền bằng nhau vẫn phải tính riêng. CASE trả lý do đầu tiên, đồng thời output số khoảng cho việc đối chiếu; không có nghĩa các lỗi khác đã được sửa.

Phải đếm giai đoạn theo MaNV/ngày **trước khi** so MaCN; nếu thêm `s.MaCN = l.MaCN` ngay vào đếm, có thể bỏ sót giai đoạn chồng ở CN khác. Cách baseline này đọc/aggregate các khoảng nhiều lần theo buổi; optimizer có thể đổi cách thực thi, không mặc định tương ứng M_f lần quét vật lý. PK/UQ hiện tại có thể hỗ trợ điều kiện bằng và ngày bắt đầu, nhưng ngày kết thúc/NULL vẫn phải kiểm tra; index mới chỉ được cân nhắc ở #55.

### 2.2. Q-A1.2 — Tổng hợp theo PT/CN và đánh dấu toàn báo cáo

**Tham số và nguồn:** giống Q-A1.1. Nối khối sau ngay sau CTE dùng chung **thay cho** SELECT kết thúc Q-A1.1. Đây là một câu lệnh khác; không thể chạy riêng SELECT từ CTE của câu trước.

```sql
, TongHop AS
(
    SELECT MaNV, HoTen, MaCN, TenCN,
           COUNT_BIG(*) AS SoBuoiHoanThanh,
           SUM(CONVERT(BIGINT, CASE WHEN LyDoBatThuong IS NULL
                                   THEN 1 ELSE 0 END)) AS SoBuoiHopLe,
           SUM(CONVERT(BIGINT, CASE WHEN LyDoBatThuong IS NOT NULL
                                   THEN 1 ELSE 0 END)) AS SoBuoiBatThuong,
           SUM(TienHopLe) AS TienTuBuoiHopLe
    FROM PhanLoai
    GROUP BY MaNV, HoTen, MaCN, TenCN
)
SELECT *,
       SUM(SoBuoiBatThuong) OVER () AS SoBatThuongToanBaoCao,
       SUM(TienTuBuoiHopLe) OVER () AS TienHopLeToanPhamVi,
       CASE WHEN SUM(SoBuoiBatThuong) OVER () > 0
            THEN N'Chưa đầy đủ - kết quả một phần'
            ELSE N'Không có buổi bất thường trong dữ liệu đã đọc'
       END AS TrangThaiDuLieu
FROM TongHop
ORDER BY MaNV, MaCN;
```

GROUP BY MaNV/MaCN cùng nhãn hiển thị; ORDER BY cho kết quả ổn định. Mỗi nhóm chứa cả buổi hợp lệ và bất thường; không WHERE bỏ bất thường trước tổng hợp. Window aggregate gắn trạng thái của **toàn phạm vi lọc** vào mọi nhóm, nên nhóm CN1 đủ dữ liệu không làm báo cáo chung che lỗi CN2. Nếu tất cả buổi đều bất thường, SUM tiền là NULL, không COALESCE thành tổng cuối cùng 0. Nếu không có lịch nguồn, danh sách nhóm rỗng; caller vẫn trả header và kết quả Q-A1.3, không suy từ danh sách rỗng rằng báo cáo đã hoàn tất.

Chi tiết các mức và buổi bất thường lấy từ Q-A1.1; mỗi buổi hợp lệ mang đúng tiền của mức tại ngày đó. Không nhân tổng số buổi với một mức hiện tại. Đọc M_f dòng để tạo G nhóm; nhóm/sắp xếp và dữ liệu trung gian cần CPU/bộ nhớ, có thể spill nếu kế hoạch thiếu bộ nhớ, chưa có số đo để khẳng định xảy ra. SUM(BIGINT) trả BIGINT nên baseline chuyển biểu thức tiền sang DECIMAL(38,0) trước SUM; kết quả vẫn là số nguyên đồng và kiểu cột tiền vẫn BIGINT. DECIMAL cũng có giới hạn, không coi đó là vô hạn.

**Ví dụ theo #47:** nguồn đúng có 5 buổi: CN1 = 200.000, CN2 = 420.000, toàn phạm vi = 620.000 đồng. Bỏ khoảng mức 203 thì vẫn 5 dòng PhanLoai; 504/505 có tiền NULL và lý do thiếu mức. Tổng hợp: 3 buổi hợp lệ, 2 bất thường, CN1 = 200.000, CN2 = 120.000, toàn phạm vi = **320.000 đồng một phần**, trạng thái chưa đầy đủ. Nếu hai khoảng bao phủ cùng ngày thì buổi đó bất thường, không nhân đôi tiền. Nếu một buổi sai MaCN thì vẫn giữ trong PhanLoai theo phạm vi lịch nguồn và gắn lý do sai CN.

### 2.3. Q-A1.3 — Xác định tạm tính do thời điểm/lịch chưa xử lý

```sql
SELECT COUNT_BIG(*) AS SoLichDaDatDaQuaGio,
       CONVERT(BIT, CASE WHEN CONVERT(DATE, @ThoiDiem) < @DenNgay
                              OR COUNT_BIG(*) > 0
                         THEN 1 ELSE 0 END) AS LaTamTinh
FROM dbo.LICH_HEN_PT AS l
WHERE l.TrangThai = 0
  AND l.NgayTap >= @TuNgay AND l.NgayTap < @DenNgay
  AND (@MaNV IS NULL OR l.MaNV = @MaNV)
  AND (@MaCN IS NULL OR l.MaCN = @MaCN)
  AND (l.NgayTap < CONVERT(DATE, @ThoiDiem)
       OR (l.NgayTap = CONVERT(DATE, @ThoiDiem)
           AND l.ThoiGianBatDau <= CONVERT(TIME(0), @ThoiDiem)));
```

Chỉ SELECT các cột trong hợp đồng C, không đổi TrangThai hay trừ buổi. Tần suất 24/tháng, quy mô Z_f lịch khớp trong T_f lịch kỳ; kết quả một hàng đếm không chứng minh chỉ đọc một dòng. Trạng thái tạm tính độc lập với chưa đầy đủ: kỳ đã kết thúc và không có lịch chờ vẫn chưa đầy đủ nếu Q-A1.1 tìm lỗi. Nếu chỉ đếm tồn tại thì có thể cân nhắc EXISTS khi không cần con số, nhưng đó là lựa chọn cần đánh giá, không khẳng định nhanh hơn.

Mốc “đã qua giờ” ở đây là **đã tới giờ bắt đầu, bao gồm đúng thời điểm bắt đầu**, không phải hết buổi một giờ sau đó. QT-A08 chỉ nói lịch Đã đặt đã qua giờ; [QT-C7 và quy tắc C17](../../gd1/c/quy-trinh.md) quy định chuyển 0 → 2 khi ngày giờ tập <= bây giờ, phù hợp quyết định nhóm #2/#11 và R20. Vì vậy giữ điều kiện `ThoiGianBatDau <= thời gian hiện tại` trong SQL. Lịch 18:00 còn trạng thái 0 phải được đếm từ 18:00, không đợi 19:00; không thêm thuộc tính giờ kết thúc vào hợp đồng A–C.

### 2.4. Tính nhất quán giữa các output

Q-A1.1, Q-A1.2, Q-A1.3 phải dựa trên cùng trạng thái nghiệp vụ và cùng @ThoiDiem khi trả một báo cáo. Đặt chúng trong BEGIN TRAN ở READ COMMITTED không tự bảo đảm các SELECT nhìn cùng phiên bản. RCSI cung cấp nhất quán mức câu lệnh, không mặc nhiên cho cả ba câu. SNAPSHOT cho cả transaction cần điều kiện cấu hình CSDL; phương án khóa SERIALIZABLE có thể tăng chờ khóa. #55 cần chọn một cơ chế cùng nhóm, không ALTER DATABASE hoặc bật isolation ở đây.

Khối CTE là baseline giải thích logic, **không lưu cache kết quả**. Chạy cả Q-A1.1 và Q-A1.2 bằng cách lặp CTE sẽ lặp công việc đọc/phân loại, khác với tái sử dụng một tập kết quả đã có trong bộ nhớ/tạm của phiên. #55 cân nhắc cách trả nhiều output và tái sử dụng dữ liệu, tính cả chi phí giữ kết quả; chưa tạo bảng tổng hợp hay đổi schema.

Temporary table là phương án tái sử dụng tập PhanLoai cần đánh giá ở #55; phải tính chi phí tạo/ghi/đọc tempdb và cách giữ snapshot nhất quán. Không thay CTE hiện tại, không triển khai bảng tạm tại đây và không mặc định phương án đó nhanh hơn.

## 3. KB-A2 — Kiểm tra và ghi điều chuyển

Các câu dưới đây là **thành phần của cùng một giao tác**: kiểm tra hồ sơ → lịch sử → lịch vướng → đóng cũ → mở mới. Không được triển khai thành các bước autocommit rời. Tần suất tối đa dự trù khoảng 10 lượt/tháng, là phần PT trong giả định điều chuyển chung; các bước sau không chạy nếu bước trước từ chối.

### 3.1. Q-A2.1 — Hồ sơ PT và chi nhánh đích

```sql
SELECT MaNV, HoTen, ChucVu, MaCNHienTai
FROM dbo.NHAN_VIEN
WHERE MaNV = @MaNV;

SELECT MaCN, TenCN
FROM dbo.CHI_NHANH
WHERE MaCN = @MaCNDich;
```

Input @MaNV/@MaCNDich INT; đọc đúng các cột hiển thị/kiểm tra, kết quả mỗi câu 0/1 dòng theo PK. Từ chối nếu thiếu NV/CN hoặc ChucVu khác PT. Không dùng MaCNHienTai làm nguồn xác định duy nhất CN hôm nay nếu job trễ. Nếu cần hiển thị tên CN cũ, đọc CHI_NHANH theo @MaCNCu sau bước tiếp theo (0/1 dòng). Tra theo PK có đường truy cập sẵn, nhưng thời gian vẫn có thể chịu chờ khóa; không cần mặc định thêm index cho các phép tra này.

### 3.2. Q-A2.2 — Giai đoạn hiện tại và thay đổi chờ hiệu lực

```sql
SELECT MaLSCT, MaNV, MaCN, NgayBatDau, NgayKetThuc,
       CASE WHEN NgayBatDau <= @D THEN N'Bao phủ hôm nay'
            ELSE N'Chờ hiệu lực' END AS LoaiGiaiDoan
FROM dbo.LICH_SU_CONG_TAC
WHERE MaNV = @MaNV
  AND (NgayKetThuc IS NULL OR NgayKetThuc >= @D)
ORDER BY NgayBatDau, MaLSCT;
```

Với miền ngày hợp lệ của #43, điều kiện này lấy mọi giai đoạn đang bao phủ D hoặc bắt đầu sau D, không lấy giai đoạn đã kết thúc. Kiểm tra có **đúng một** dòng bao phủ D, không có dòng chờ; từ chối 0 hoặc >1 giai đoạn hiện tại. Lấy @MaLSCT, @MaCNCu, @NgayBatDauCu từ dòng duy nhất đó; so @MaCNDich khác @MaCNCu. Nếu giai đoạn đã có NgayKetThuc hữu hạn từ D trở đi thì đó là thay đổi nghỉ/đóng công tác đã hẹn, phải đối chiếu điều kiện “chưa có thay đổi chờ hiệu lực” của QT-A03, không ghi đè yêu cầu nghỉ trước đó bằng điều chuyển mới.

Chức vụ cố định R02; công tác theo R08, D/D+1 theo quyết định #13. Số dòng liên quan ≤ L_n; luồng thông thường trả 1 dòng, ví dụ trước chuyển là 1001. UQ(MaNV, NgayBatDau) hỗ trợ cấu trúc tra theo NV nhưng không bảo đảm khoảng không chồng và không cấm hai giai đoạn cùng kết thúc mở. Tìm khoảng còn hiệu lực vẫn phải kiểm tra NgayKetThuc. Một kết quả hiện tại duy nhất từ SELECT chưa bảo vệ được bước sau khỏi phantom hoặc yêu cầu đồng thời.

### 3.3. Q-A2.3 — Lịch vướng từ ngày hiệu lực

```sql
SELECT MaLH, MaNV, MaCN, NgayTap, ThoiGianBatDau, TrangThai
FROM dbo.LICH_HEN_PT
WHERE MaNV = @MaNV
  AND TrangThai = 0
  AND NgayTap >= @D1
  AND MaCN <> @MaCNDich
ORDER BY NgayTap, ThoiGianBatDau, MaLH;
```

Input mã PT, đích và D1; chỉ đọc hợp đồng C, không cần JOIN gói/hội viên. Xét F_n lịch Đã đặt từ D1, trả K_n lịch sai CN đích; có ít nhất một thì từ chối và trả danh sách cho quản lý nhân sự. Lịch Hủy/Đã hoàn thành không bị chuyển trạng thái hoặc tự đổi CN. Lịch ở đúng CN đích không phải lịch vướng theo QT-A03; trên dữ liệu nhất quán trước chuyển, PT thường chưa có lịch hợp lệ ở CN đích nếu chưa có giai đoạn ở đó.

Ví dụ 507 tại CN1, ngày 17/10, 18:00, trạng thái 0 làm yêu cầu 101 → CN2 từ 16/10 bị từ chối. K_n = 0 cho ví dụ thành công, K_n = 1 cho ví dụ bị từ chối. Không đặt chân trời ngày kết thúc mới để giảm truy vấn vì #47 chưa giới hạn lịch tương lai. Cần xem đường truy cập theo MaNV/trạng thái/ngày ở #55 cùng chủ bảng C; số liệu C trong ma trận là giả định, không biết số dòng quét hoặc thời gian chờ.

### 3.4. Q-A2.4 — Đóng giai đoạn cũ

```sql
UPDATE dbo.LICH_SU_CONG_TAC
SET NgayKetThuc = @D
WHERE MaLSCT = @MaLSCT
  AND MaNV = @MaNV
  AND MaCN = @MaCNCu
  AND NgayBatDau = @NgayBatDauCu
  AND NgayBatDau <= @D
  AND NgayKetThuc IS NULL;

IF @@ROWCOUNT <> 1
    THROW 51000, N'Giai đoạn đã thay đổi; hủy giao tác và kiểm tra lại.', 1;
```

Input lấy từ Q-A2.2 sau khi mọi điều kiện được chấp nhận; output thuộc tính NgayKetThuc đổi trên đúng 1 dòng. Baseline nhận luồng có khoảng hiện tại còn mở; giai đoạn đã đóng trước không bị ghi đè. Điều kiện so trạng thái cũ phát hiện một số tranh chấp, **không thay thế** kiểm soát đồng thời toàn giao tác. THROW phải được caller bao bởi xử lý lỗi/rollback toàn giao tác; đoạn này không tự commit. Chi phí gồm tìm dòng, log và khóa UPDATE; không suy chi phí chỉ từ một dòng thay đổi.

### 3.5. Q-A2.5 — Mở giai đoạn mới

```sql
INSERT INTO dbo.LICH_SU_CONG_TAC
    (MaNV, MaCN, NgayBatDau, NgayKetThuc)
OUTPUT inserted.MaLSCT, inserted.MaNV, inserted.MaCN,
       inserted.NgayBatDau, inserted.NgayKetThuc
VALUES (@MaNV, @MaCNDich, @D1, NULL);
```

Ghi đúng 1 dòng, MaLSCT tự sinh INT IDENTITY; không cấp mã thủ công, không yêu cầu liên tiếp. Ràng buộc PK/UQ/FK/CHECK của #43 vẫn có hiệu lực, nhưng INSERT qua UQ không chứng minh không chồng khoảng. Input @D1 = @D+1, không cùng ngày kết thúc cũ, không hồi tố. MaCNHienTai giữ nguyên trong D; không UPDATE NHAN_VIEN, không ghi HHCN hoặc LICH_HEN_PT. Lỗi INSERT phải rollback cả Q-A2.4; không để nhân viên chỉ bị đóng giai đoạn cũ.

### 3.6. Phân tích transaction và đồng thời

| Tình huống | Yêu cầu tính đúng / giới hạn baseline |
|---|---|
| Hai yêu cầu điều chuyển cùng NV | Các bước kiểm tra và hai bước ghi phải được tuần tự hóa cho NV đó; bên sau phải kiểm tra lại. UQ ngày bắt đầu hoặc kiểm tra @@ROWCOUNT chỉ là lớp phát hiện thêm, không phải lời giải đầy đủ |
| C đặt một lịch mới vào CN cũ sau Q-A2.3 nhưng trước commit | Một lần SELECT không thấy lịch vướng không bảo vệ khoảng rỗng. C và A phải cùng protocol để không commit cả lịch mất hợp lệ lẫn điều chuyển |
| Sửa lịch đã có hoặc thêm giai đoạn mới đồng thời | Phải bảo vệ cả các dòng đã đọc và miền điều kiện để không sinh phantom/chồng khoảng |
| Ghi một bước lỗi hoặc deadlock | Rollback toàn bộ; nếu có retry phải đọc/kiểm tra lại các điều kiện, không chỉ chạy lại INSERT |

Hướng cần đánh giá ở #55: khóa phạm vi dưới SERIALIZABLE hoặc protocol tuần tự theo NV mà cả A và C đều tuân thủ. Chỉ khóa dòng NHAN_VIEN ở A mà C không tham gia không đủ chứng minh chống đặt lịch đồng thời. SNAPSHOT cung cấp ảnh đọc nhất quán nhưng không tự loại write skew giữa bảng lịch và lịch sử. Thứ tự lấy khóa, phạm vi khóa, timeout/retry và tính lại ngày D khi bắt đầu lại cần được chốt cùng C. Không chọn chính sách retry định lượng, lock hint hoặc isolation chính thức trong Issue #51.

Kiểm soát đồng thời giữa điều chuyển A và đặt lịch C là **yêu cầu bắt buộc tại #55**, không phải tối ưu tùy chọn. Kiểm thử một phiên của baseline ở mục 7 không chứng minh yêu cầu đồng thời này đã được giải quyết.

## 4. KB-A3 — Hai cách lấy cùng danh sách nhân viên hiện tại

### 4.1. Q-A3.0 — Chi nhánh tồn tại

```sql
SELECT MaCN, TenCN
FROM dbo.CHI_NHANH
WHERE MaCN = @MaCN;
```

Input INT; kết quả 0/1 theo PK, tần suất 120 lượt/ngày, dùng chung trước một trong hai phương án. Không có CN khác với có CN nhưng không có NV. Hai câu danh sách dưới trả cùng bộ cột; TenCN lấy từ câu này, không cần lặp JOIN CHI_NHANH trong cả hai mẫu.

### 4.2. Q-A3.1 — Đọc MaCNHienTai lưu sẵn

```sql
SELECT MaNV, HoTen, SDT, ChucVu, MaCNHienTai
FROM dbo.NHAN_VIEN
WHERE MaCNHienTai = @MaCN
ORDER BY MaNV;
```

Đọc MaCNHienTai và cột trả về, không có GROUP BY hay ghi dữ liệu. Tần suất 120/ngày nếu dùng phương án này. Số kết quả A_b, phân bố đều minh họa khoảng 58/CN; bảng NV khoảng 700 dòng. #43 chỉ có PK trên MaNV, không có chỉ mục riêng MaCNHienTai trong DDL A; baseline có thể phải xét N dòng để lọc. Cần xem kế hoạch trước kết luận quét/seek hoặc lợi ích thêm index. R07/QT-A05 là điều kiện tính đúng; FK chỉ chứng minh CN tồn tại, không chứng minh đồng bộ thành công.

### 4.3. Q-A3.2 — JOIN lịch sử bao phủ hôm nay

```sql
SELECT n.MaNV, n.HoTen, n.SDT, n.ChucVu,
       s.MaCN AS MaCNHienTai
FROM dbo.NHAN_VIEN AS n
JOIN dbo.LICH_SU_CONG_TAC AS s ON s.MaNV = n.MaNV
WHERE s.MaCN = @MaCN
  AND s.NgayBatDau <= @D
  AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc >= @D)
ORDER BY n.MaNV;
```

Input thêm @D là cùng ngày hiện tại đang đối chiếu. Đọc LSCT.MaNV/MaCN/ngày đầu/cuối và NV.MaNV/HoTen/SDT/ChucVu; cột MaCNHienTai trả về ở đây **suy từ s.MaCN**, không đọc giá trị lưu sẵn để giả tạo kết quả bằng nhau. Không GROUP BY/DISTINCT để che lịch sử chồng. Tần suất là cùng 120 lượt/ngày **thay thế** Q-A3.1, không 240 lượt. Quy mô ứng viên tới L = 1.000 lịch sử và N = 700 NV ở bộ giả định; số kết quả A_b khi R08 đúng. JOIN thêm không đủ chứng minh phương án này chậm hơn.

Trước so sánh, kiểm tra R08 **trên mọi CN** để không bỏ sót NV có hai giai đoạn cùng ngày ở hai CN khác nhau:

```sql
SELECT MaNV, COUNT_BIG(*) AS SoGiaiDoan
FROM dbo.LICH_SU_CONG_TAC
WHERE NgayBatDau <= @D
  AND (NgayKetThuc IS NULL OR NgayKetThuc >= @D)
GROUP BY MaNV
HAVING COUNT_BIG(*) > 1
ORDER BY MaNV;
```

Đây là phép kiểm tra tính nhất quán phục vụ đối chiếu, không thêm một truy vấn bắt buộc cho mỗi lượt danh sách và không đặt tần suất vận hành mới. Khi có lỗi thì báo dữ liệu bất thường; không dùng kết quả JOIN nhân dòng để so tốc độ, không dùng MIN CN để chọn vị trí tùy ý.

R07 + R08 và cùng trạng thái đọc là điều kiện hai phương án cho cùng tập MaNV. Ví dụ #47 ngày 15/10 CN1 có 101/102/103; ngày 16/10 sau job CN1 chỉ có 103, CN2 có 101/104. Job chưa chạy thì Q-A3.1 còn CN1 = 101/102/103, Q-A3.2 cho CN1 = 103: đây là sai lệch đồng bộ phải xử lý, không phải kết quả tương đương. Đối chiếu ở hai thời điểm khác nhau hoặc qua lúc job commit cũng không chứng minh một phương án sai; cần cố định ngày và trạng thái đọc.

## 5. Q-J — Chi phí duy trì MaCNHienTai (ngoài lượt KB-A3)

Mục đích: QT-A05 đồng bộ ngày @D. Tần suất mặc định 1/ngày, không nhân theo 120 lượt xem. Mỗi lần retry là một lượt job thêm, chưa có số liệu retry; không tự chốt số. Không triển khai job/scheduler hoặc nơi lưu trạng thái trong tài liệu này.

### 5.1. Q-J.1 — Tập trạng thái đề xuất và phát hiện lỗi

```sql
SELECT n.MaNV, n.MaCNHienTai AS MaCNDangLuu,
       g.SoGiaiDoan,
       CASE WHEN g.SoGiaiDoan = 1 THEN g.MaCN
            ELSE NULL END AS MaCNDeXuat,
       CASE WHEN g.SoGiaiDoan > 1 THEN N'Chồng giai đoạn'
            ELSE NULL END AS LoiDuLieu
FROM dbo.NHAN_VIEN AS n
OUTER APPLY
(
    SELECT COUNT_BIG(*) AS SoGiaiDoan, MIN(s.MaCN) AS MaCN
    FROM dbo.LICH_SU_CONG_TAC AS s
    WHERE s.MaNV = n.MaNV
      AND s.NgayBatDau <= @D
      AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc >= @D)
) AS g
ORDER BY n.MaNV;
```

Đọc N NV, tra lịch sử của mỗi NV; kết quả N dòng, gồm cả người nghỉ (0 giai đoạn → NULL). `MaCNDeXuat = NULL` khi lỗi không được hiểu là cho nghỉ việc; phải kiểm tra LoiDuLieu/SoGiaiDoan trước ghi. Lỗi chồng khoảng khiến job thất bại về dữ liệu, không đánh dấu thành công hoặc chọn MIN để cập nhật. Chi phí tra/aggregate phụ thuộc đường truy cập UQ(MaNV,NgayBatDau) và số giai đoạn; không giả định tương ứng một lần quét toàn L duy nhất.

### 5.2. Q-J.2 — Baseline UPDATE các giá trị thực sự khác

Khối CTE sau dùng làm nguồn cho một UPDATE, chỉ dành cho trạng thái nhất quán **không có lỗi SoGiaiDoan > 1** đã được kiểm tra. Cần cùng transaction/protocol giữa kiểm tra và ghi; chạy Q-J.1 xong rồi UPDATE rời rạc không đủ bảo vệ khỏi thay đổi lịch sử. Không dùng điều kiện bỏ qua riêng các NV lỗi rồi thông báo job thành công.

```sql
;WITH DeXuat AS
(
    SELECT n.MaNV, g.SoGiaiDoan,
           CASE WHEN g.SoGiaiDoan = 1 THEN g.MaCN
                ELSE NULL END AS MaCNMoi
    FROM dbo.NHAN_VIEN AS n
    OUTER APPLY
    (
        SELECT COUNT_BIG(*) AS SoGiaiDoan, MIN(s.MaCN) AS MaCN
        FROM dbo.LICH_SU_CONG_TAC AS s
        WHERE s.MaNV = n.MaNV
          AND s.NgayBatDau <= @D
          AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc >= @D)
    ) AS g
)
UPDATE n
SET MaCNHienTai = d.MaCNMoi
FROM dbo.NHAN_VIEN AS n
JOIN DeXuat AS d ON d.MaNV = n.MaNV
WHERE NOT EXISTS (SELECT 1 FROM DeXuat WHERE SoGiaiDoan > 1)
  AND (n.MaCNHienTai <> d.MaCNMoi
       OR (n.MaCNHienTai IS NULL AND d.MaCNMoi IS NOT NULL)
       OR (n.MaCNHienTai IS NOT NULL AND d.MaCNMoi IS NULL));
```

Đọc NV.MaNV/MaCNHienTai và LSCT.MaNV/MaCN/ngày, cập nhật duy nhất NV.MaCNHienTai. Kiểm tra toàn tập ngăn UPDATE chọn CN từ dữ liệu chồng; tuy nhiên 0 dòng ảnh hưởng có thể do không có gì thay đổi **hoặc do lỗi**, nên không được dựa vào @@ROWCOUNT = 0 để đánh dấu job thành công. Giai đoạn triển khai phải giữ kết quả Q-J.1/trạng thái lỗi nhất quán và báo lỗi rõ; câu UPDATE không tự tạo cơ chế giám sát.

Nếu chỉ ghi giá trị khác, ảnh hưởng U dòng với 0 ≤ U ≤ N; vẫn đọc/kiểm tra khi U = 0. CTE không bảo đảm materialize, có thể đọc lại LSCT cho kiểm tra NOT EXISTS và cho UPDATE; thêm Q-J.1 là thêm công việc đọc, không tính thành một lần đọc duy nhất. Điều kiện NULL tách tường minh, không dùng mã CN sentinel. FK NO ACTION còn nguyên, CN mới phải tồn tại.

Ví dụ ngày 16/10: 101 đổi 1→2, 102 đổi 1→NULL, 103 giữ 1, 104 giữ 2; với bốn NV minh họa U = 2. Chạy lại cùng ngày trên cùng dữ liệu cho U = 0 và cùng kết quả. Hành vi này đã được kiểm thử trên fixture riêng ở mục 7; chưa triển khai scheduled job. Cần giám sát trạng thái, phát hiện thất bại/trễ, chạy lại sau xử lý lỗi; chọn nơi lưu trạng thái và chính sách retry ở bước triển khai sau. Nếu lần chạy lại đã sang ngày khác, không được áp snapshot ngày cũ vào cột “hiện tại”; phải xác định ngày nghiệp vụ hiện tại và đối chiếu lại yêu cầu đồng bộ.

Khi benchmark tại [#63](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/63), phải tính cả chi phí Q-J.1/Q-J.2, giám sát và retry theo tải giả định cùng các lượt KB-A3, không chỉ so SELECT Q-A3.1/Q-A3.2. Chưa có số đo hiệu năng trong Issue #51.

## 6. Ưu tiên tối ưu và vấn đề cần quyết định ở #55

| Ưu tiên | Truy vấn | Điều cần đánh giá, chưa phải giải pháp được đo |
|---|---|---|
| Cao | Q-A1.1/Q-A1.2 | Lọc tháng/trạng thái/bộ lọc tùy chọn trước tra khoảng; cách dùng lại tập phân loại giữa chi tiết/tổng hợp; đường truy cập LSCT và mức theo NV/CN + ngày; số khoảng khớp, bộ nhớ nhóm/sort |
| Cao về tính đúng | Q-A2.2/Q-A2.3/Q-A2.4/Q-A2.5 | Phạm vi bảo vệ phantom, protocol dùng chung A–C, thứ tự khóa, phát hiện xung đột và rollback/retry. Quy mô ghi nhỏ nhưng có thể chặn đặt lịch |
| Theo số đo | Q-A3.1/Q-A3.2 và Q-J | Tổng chi phí đọc + duy trì; xác nhận cùng kết quả trước so hiệu quả. Với N nhỏ, có thể chênh lệch không đáng kể |
| Sau khi có plan | Q-A1.3 | COUNT so với EXISTS khi chỉ cần cờ; giữ số đếm nếu output cần. Xem chi phí quét lịch chờ, không loại bước xác định tạm tính để giảm chi phí |

Owner và nhóm cần quyết định: (1) cơ chế nhất quán cho nhiều output A1, (2) protocol điều chuyển/đặt lịch với C, gồm retry và thời điểm chốt ngày, (3) cách lưu/giám sát trạng thái job và bảo đảm lỗi không bị hiểu là thành công. Cần số liệu chân trời đặt lịch/phân bố F_n để ước lượng Q-A2.3 và phân bố tải thực để đánh giá các bộ lọc; chưa đủ dữ liệu thì giữ biến và giả định #47.

Đường truy cập lịch PT là bảng C sở hữu; A đề xuất để C phối hợp, không tự thêm index/schema của C. Các PK/UNIQUE sẵn có của A được tính là cấu trúc nền #43; không gọi baseline là không có mọi chỉ mục.

Tài liệu kỹ thuật tham khảo: [Microsoft Learn — SUM](https://learn.microsoft.com/en-us/sql/t-sql/functions/sum-transact-sql) về kiểu kết quả tổng, [SET TRANSACTION ISOLATION LEVEL](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-transaction-isolation-level-transact-sql) và [Transaction locking and row versioning](https://learn.microsoft.com/en-us/sql/relational-databases/sql-server-transaction-locking-and-row-versioning-guide) về mức nhất quán, khóa và phiên bản. Các nguồn này giải thích ngữ nghĩa SQL Server, không cung cấp số đo hiệu năng cho dữ liệu FitLife Hub.
## 7. Kiểm thử baseline trên SQL Server

### 7.1. Môi trường và cách thực hiện

- Instance: `.\SQLEXPRESS`, SQL Server 2022 Express `16.0.1000.6`.
- CSDL kiểm thử riêng: `FitLife_A51_Review_437f1b64`, tách khỏi CSDL dự án; giữ lại để đối chiếu. Không thay đổi schema của repo hoặc module khác.
- Cài nguyên DDL A từ `sql/01_tables_a.sql`. Dùng fixture nhỏ theo #47: NV 101–104, LSCT 1001–1005, mức 201–203, lịch 501–506; CN3 rỗng phục vụ trường hợp không có kết quả. Các ca lỗi được tạo riêng và reset fixture giữa các nhóm, không phải sinh dữ liệu lớn.
- DDL C chưa có trên các nhánh remote hiện có. Mock `LICH_HEN_PT` chỉ gồm MaLH INT PK, MaNV INT NOT NULL FK, MaCN INT NOT NULL FK, NgayTap DATE NOT NULL, ThoiGianBatDau TIME(0) NOT NULL, TrangThai TINYINT NOT NULL CHECK IN (0,1,2). Đây là lựa chọn kiểu cho mock, không chốt kiểu MaLH/TrangThai của C hoặc bổ sung hợp đồng A–C.
- Harness PowerShell dùng System.Data.SqlClient, trích trực tiếp 15 khối SQL từ tài liệu: ghép CTE chung với một trong hai câu kết thúc A1, thực thi đủ 13 mẫu Q và SELECT kiểm tra chồng khoảng A3. Các tham số lấy từ ví dụ; câu kiểm tra và các nhánh từ chối/rollback do harness điều phối đúng luồng đã mô tả.
- Harness cục bộ: `%TEMP%\fitlife-a51-baseline-review.ps1`; kết quả expected/actual: `%TEMP%\fitlife-a51-baseline-results.json`. Hai tệp này phục vụ kiểm tra, không phải script triển khai. Bảng dưới ghi lại kết quả thực thi, không suy PASS từ rà soát văn bản.

Lần chuẩn bị đầu tiên dùng fixture chồng lịch sử trùng ngày bắt đầu 16/10, bị UNIQUE của #43 từ chối trước khi kiểm tra guard cuối. Fixture đã sửa thành khoảng 15–17/10 (khác ngày bắt đầu các dòng có sẵn nhưng vẫn phủ 16/10); lần chạy đầy đủ dưới đây dùng CSDL mới và hoàn tất 29 ca, không có FAIL còn lại. Không sửa baseline CTE/OUTER APPLY để làm test đạt.

### 7.2. Expected / actual

Các số tiền là đồng. Chuỗi actual phân tách bằng dấu `;` theo thứ tự các đại lượng ghi ở expected; ô trống biểu thị SQL NULL khi nêu ở expected. Các ca lỗi hoa hồng đều yêu cầu báo cáo chưa đầy đủ và giữ một dòng cho mỗi buổi, không nhân bản buổi do khoảng chồng.

| Ca kiểm thử | Expected | Actual | Kết quả |
|---|---|---|---|
| A1 transfer and rate change | 5 rows; CN1 200000; CN2 420000; total 620000; 0 abnormal | 5;200000;420000;620000;0 | PASS |
| A1 ordinary branch | 2 sessions; 200000 | 2;200000 | PASS |
| A1 missing rate | 5 rows; abnormal 2; partial 320000; incomplete | 5;2;320000;Chưa đầy đủ - kết quả một phần | PASS |
| A1 overlapping rate | 5 rows; abnormal 1; partial 470000; incomplete | 5;1;470000;Chưa đầy đủ - kết quả một phần | PASS |
| A1 cross-branch history overlap | 5 rows; abnormal 1; partial 470000; incomplete | 5;1;470000;Chưa đầy đủ - kết quả một phần | PASS |
| A1 missing history | 5 rows; abnormal 3; partial 200000; incomplete | 5;3;200000;Chưa đầy đủ - kết quả một phần | PASS |
| A1 wrong branch | 5 rows; abnormal 1; partial 500000; incomplete | 5;1;500000;Chưa đầy đủ - kết quả một phần | PASS |
| A1 all abnormal | 5 abnormal; money NULL; incomplete | 5;;Chưa đầy đủ - kết quả một phần | PASS |
| A1 empty report | 0 groups | 0 | PASS |
| A1 overdue 2026-10-27T17:59:59 | count 0; provisional True | 0;True | PASS |
| A1 overdue 2026-10-27T18:00:00 | count 1; provisional True | 1;True | PASS |
| A1 overdue 2026-10-27T18:30:00 | count 1; provisional True | 1;True | PASS |
| A1 overdue 2026-10-27T19:00:00 | count 1; provisional True | 1;True | PASS |
| A1 overdue 2026-10-28T00:00:00 | count 1; provisional True | 1;True | PASS |
| A1 closed month no pending | 0; provisional False | 0;False | PASS |
| A2 prerequisites | PT; target2; one open interval; zero conflicts | PT;2;1;0 | PASS |
| A2 successful transfer | old ends15; new starts16 CN2; cache1 | 2026-10-15;2026-10-16;2;1 | PASS |
| A2 pending transfer | 2 rows; pending | 2;Chờ hiệu lực | PASS |
| A2 conflict rejects before writes | 507; one open interval | 507;1;1 | PASS |
| A2 rollback failed insert | error547; one original open interval | True;1;1 | PASS |
| A2 stale update | error51000 | True | PASS |
| A3 Oct15 equal | CN1 exists; both 101,102,103 | 1;101,102,103;101,102,103 | PASS |
| A3 stale cache detected | cache101,102,103; history103 | 101,102,103;103 | PASS |
| J proposal | 4 rows;101->2;102->NULL | 4;2; | PASS |
| J sync | 2 updated | 2 | PASS |
| J rerun | 0 updated | 0 | PASS |
| A3 after sync CN1 | both 103 | 103;103 | PASS |
| A3 after sync CN2 | both 101,104 | 101,104;101,104 | PASS |
| J overlap guard | NV101 count2; error;0 updated | 2;Chồng giai đoạn;0 | PASS |

### 7.3. Giới hạn và đối chiếu acceptance criteria

Tổng kết lần thực thi: **29 PASS, 0 FAIL**. Q-A1.3 trước 18:00 chưa đếm, đúng 18:00 và các mốc sau đó đếm lịch trạng thái 0; tháng đã kết thúc và lịch đã xử lý cho cờ tạm tính false. Rollback điều chuyển được kiểm tra bằng cách cố tình để INSERT gặp FK lỗi 547 sau UPDATE, rồi rollback và đối chiếu lại một khoảng cũ còn mở. Guard UPDATE sai trạng thái trả lỗi 51000. Các lỗi có chủ đích này là expected, không phải lỗi baseline chưa xử lý.

Mock không có MaGHV, nghiệp vụ gói/trừ buổi, kiểm soát quyền, chống trùng lịch hoặc đường ghi chính thức của C; kết quả không chứng minh tích hợp C hoàn chỉnh. Test lịch vướng là một phiên với lịch 507 đã tồn tại: harness từ chối trước ghi; chưa thử race hai phiên đặt lịch/điều chuyển. Test Q-J là chạy trực tiếp các câu baseline, không chạy scheduler, không kiểm tra hạ tầng giám sát hay retry thực tế. Các phần này thuộc #55 và giai đoạn triển khai sau. CSDL cuối đang chứa fixture lỗi chồng khoảng của ca cuối để đối chiếu guard, không dùng làm dữ liệu nghiệp vụ.

Không chạy benchmark, không bật STATISTICS IO/TIME, không đo hoặc kết luận nhanh/chậm. #63 phải so sánh cùng trạng thái dữ liệu và tính cả chi phí đồng bộ bên cạnh SELECT. Không có index, trigger, stored procedure, scheduled job hoặc schema mới được triển khai vào source trong Issue #51.

| Acceptance criteria #51 | Nội dung đáp ứng |
|---|---|
| Ma trận tham chiếu R/W từng bảng + tần suất và nhận xét | Ma trận I/R/U/D theo quan hệ, bảng R/W chi tiết, số bộ ước lượng và nhận xét trong ma-tran-tham-chieu.md; giữ nguyên tần suất #47 |
| Mẫu phân tích câu lệnh, bảng, điều kiện lọc, cột trả về, tần suất và nhận xét | 13 mẫu Q trong mục 2–5; baseline và kết quả thực thi ở mục 7, kèm giới hạn mock |

Các lựa chọn triển khai còn chuyển tiếp: temporary table so với lặp CTE, snapshot nhất quán cho nhiều output, protocol bắt buộc A–C và retry tại #55; đo chi phí SELECT cộng duy trì MaCNHienTai ở #63. Đây không phải thay đổi nghiệp vụ hoặc blocker cho hai deliverable phân tích #51.
