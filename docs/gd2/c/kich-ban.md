# Module C · Kịch bản và ma trận truy vấn

Tần suất dưới đây là [ước tính GĐ1](../../gd1/c/bang-tan-suat.md) trên toàn chuỗi. Mã C1–C3 theo [#82](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/82), khác số thứ tự QT-C1 đến QT-C10 trong quy trình. Thời gian dùng giờ Việt Nam.

## C1 · Quét vào, quét ra

Lúc 19 giờ, khách dùng mã gói Gym tại chi nhánh khác nơi đăng ký. Cổng đọc gói, kiểm tra loại, ngày và số lượt. Gói PT hoặc hết hạn bị từ chối. Nếu là vé, giao dịch giữ khóa gói, trừ lượt và ghi phiên cùng lúc. Thử sai chi nhánh để buộc lỗi FK, kiểm tra vé vẫn còn. Hai máy quét cùng vé cuối chỉ sinh một phiên.

Khách vào lặp được ghi thêm phiên. Lúc ra, bất kỳ mã gói nào của khách cũng tìm được toàn bộ phiên mở. Chỉ phiên mới nhất có thiết bị ra, hòa thời gian thì dùng MaCI lớn hơn. Quét ra lần nữa trả 0. Nếu bỏ lỡ giờ đóng cửa, tác vụ ghi bù đúng ngày, không ghi thiết bị. D đếm phiên theo khoảng nửa mở [vào, ra), kể cả phiên bắt đầu trước tháng báo cáo.

## C2 · Xem và tranh lịch PT

Hai hội viên cùng thấy PT trống lúc 10 giờ ngày mai. Cả hai đặt cùng lúc. Mỗi giao dịch kiểm tra công tác, giờ mở cửa, chủ gói và số buổi chưa giữ. Chỉ một bên nhận mã lịch. Bên kia nhận 51016. Nếu một người đặt hai PT cùng giờ bằng hai gói, yêu cầu sau nhận 51013. Tranh một buổi cuối ở hai giờ khác nhau trả 51014 cho bên thua.

Hủy lúc 08:00 cho lịch 10:00 cùng ngày trả lại chỗ và không trừ buổi. Hủy lúc 08:00:00.001 bị từ chối. Khi điều chuyển trùng với đặt lịch, A và C cùng khóa dòng nhân viên trước khi đọc lịch, bên đến sau phải kiểm tra lại.

## C3 · Hoàn thành và trừ buổi

Đúng 10 giờ, tác vụ chọn lịch đến hạn đang ở trạng thái 0, chuyển sang 2 và trừ đúng một buổi của gói trên lịch. Khách vắng mặt vẫn tính. Thiếu số dư làm hoàn tác cả hai thay đổi. Chạy lại không trừ thêm. Chỉ chủ lịch hoàn thành được chấm một lần từ 1 đến 5. A dùng lịch trạng thái 2 để tính hoa hồng theo ngày dạy.

## Ma trận tham chiếu

R là đọc, W là ghi, RW là cả hai. CN = CHI_NHANH, NV = NHAN_VIEN, LS = LICH_SU_CONG_TAC, HV = HOI_VIEN, HM = HANG_MUC_CUNG_CAP, G = GOI_HOI_VIEN, CI = CHECK_IN, LH = LICH_HEN_PT, DG = DANH_GIA_HLV. Ma trận tính truy cập nghiệp vụ, bỏ qua tra FK nội bộ. Các dòng con không cộng dồn thành số giao dịch.

| Mã và thao tác | CN | NV | LS | HV | HM | G | CI | LH | DG | Lượt/ngày |
|---|---|---|---|---|---|---|---|---|---|---|
| C1.1 Tra quyền trong quét vào | | | | | R | R | | | | 25.000 |
| C1.2 Trừ vé | | | | | | RW | | | | 230 |
| C1.3 Ghi phiên | | | | | | | W | | | 25.000 |
| C1.4 Quét ra | | | | | | R | RW | | | ≤25.000 |
| C1.5 Đóng phiên | R | | | | | | RW | | | 12 lần đóng theo CN |
| C1.6 Hiện diện | R | | | | | R | R | | | 100 |
| C2.1 Tìm khung | R | R | R | | | | | R | | 14.500 |
| C2.2 Đặt lịch | R | R | R | R | R | R | | RW | | 2.900 |
| C2.3 Hủy | | | | | | R | | RW | | 200 |
| C3.1 Đến giờ | | | | | | RW | | RW | | 2.700 lịch |
| C3.2 Lịch sử | | | | | | R | R | R | | 500 |
| C3.3 Chấm điểm | | | | | | R | | R | W | 1.350 |
| C3.4 Hiệu suất | | | | | | | | R | R | 12 |

CI ghi nhiều nhất. Tìm phiên mở chỉ cần tập nhỏ còn thiếu giờ ra. LH được tra chỗ nhiều gấp 5 lần số lượt đặt. Phải tính cả chi phí cập nhật index khi đổi trạng thái. Số lịch hoàn thành khác số lần gọi tác vụ, một lần gọi có thể xử lý nhiều lịch.

## Mẫu phân tích truy vấn

Các câu lệnh rút gọn dưới đây trích phần quyết định cách truy cập. Xem [SQL cổng](../../../sql/03_gate_c.sql), [SQL lịch PT](../../../sql/04_pt_c.sql) và [câu đo độc lập](../../../sql/tests/c/bench.py) để chạy đầy đủ.

| Mã | Câu lệnh, bảng và điều kiện | Cột trả về hoặc thay đổi | Tần suất/ngày và nhận xét |
|---|---|---|---|
| C1.1 | `SELECT * FROM dbo.C_Quyen(@MaGHV,@Ngay)`, nối G và HM bằng MaHM | MaGHV, MaHV, SoBuoiConLai, LyDo | 25.000, dùng PK của B, không đọc lịch sử |
| C1.4 | `SELECT MaCI FROM dbo.CHECK_IN WHERE MaGHV=@g AND ThoiGianRa IS NULL` | MaCI, khi cập nhật xếp theo giờ vào và mã | ≤25.000 lượt ra, lặp theo các gói của HV, dùng IX_C_Mo |
| C2.1 | `SELECT ThoiGianBatDau FROM dbo.LICH_HEN_PT WHERE MaNV=@pt AND NgayTap=@d AND TrangThai<>1` | Giờ đã chiếm để loại khỏi danh sách | 14.500 lượt xem, UX_C_PT hỗ trợ lọc và chống trùng |
| C2.2 | `SELECT COUNT(*) FROM dbo.LICH_HEN_PT WHERE MaGHV=@g AND TrangThai=0` | Số buổi giữ chỗ | 2.900 lượt đặt, một lượt có thể xét nhiều gói, IX_C_Goi hỗ trợ tra theo gói |
| C3.1 | `SELECT TOP(1) MaLH,MaGHV FROM dbo.LICH_HEN_PT WHERE TrangThai=0 AND NgayTap<=@d ORDER BY NgayTap,ThoiGianBatDau,MaLH` | Mã lịch và gói | 2.700 lịch, IX_C_DenGio bỏ lịch đã xử lý. Thủ tục thật lọc thêm giờ và tháng |
| C3.4 | `SELECT l.MaNV,AVG(CAST(d.Diem AS decimal(5,2))) FROM dbo.LICH_HEN_PT l LEFT JOIN dbo.DANH_GIA_HLV d ON d.MaLH=l.MaLH WHERE l.TrangThai=2 AND l.MaCN=@cn AND l.NgayTap BETWEEN @tu AND @den GROUP BY l.MaNV` | PT và điểm trung bình | 12, giữ NULL khi chưa được chấm |
