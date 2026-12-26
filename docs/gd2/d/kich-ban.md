# Kịch bản và ma trận truy vấn D

Phạm Anh Kiệt · 24120197 · [#50](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/50) · [#54](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/issues/54)

Tần suất ước tính theo [GĐ1](../../gd1/d/bang-tan-suat.md). R là đọc, W là ghi, RW là đọc rồi ghi. Các thao tác của B nằm trong D1.

| Quan hệ | D1 · 1.400/ngày | D2 · 12/ngày | D3 · 12/ngày |
|---|---|---|---|
| NHAN_VIEN, LICH_SU_CONG_TAC | R | | |
| HOI_VIEN | RW | | |
| HANG_MUC_CUNG_CAP | R | | |
| TON_KHO | RW | | |
| HOA_DON | RW | R | |
| CHI_TIET_HOA_DON | RW | | |
| GOI_HOI_VIEN | W | | |
| d_TheoNgay | RW tự động | R | |
| CHI_NHANH | R qua FK | | R |
| CHECK_IN | | | R |

D2 trong ma trận là tổng thực thu. Trên cùng màn hình, truy vấn xếp hạng hàng mục đọc thêm CHI_TIET_HOA_DON và HANG_MUC_CUNG_CAP. Việc đo tách riêng tổng thực thu giúp so sánh cùng phép tính giữa ba cách đọc.

## D1 · Lập hóa đơn hỗn hợp

Lễ tân nhập mã hội viên và mã nhân viên, chọn một bình nước và hai gói Gym, giảm 50.000 đồng và chọn Thẻ. Máy chủ xác định chi nhánh từ lịch sử công tác tính cả ngày kết thúc. Đơn giá 85.000 và 550.000 cho tổng 1.150.000 đồng. Kết quả là một mã hóa đơn, hai dòng, giảm một bình, thêm hai gói và 11 điểm.

| Bước | Điều kiện và cột | Kết quả |
|---|---|---|
| Chống lặp | MaYeuCau duy nhất, so sánh SHA-256 của nội dung đơn | Trả MaHD cũ nếu cùng yêu cầu, từ chối nếu đổi nội dung |
| Xác minh | MaNV, MaCNHienTai, khoảng công tác, MaHV, MaHM, Gia, DangKinhDoanh | Chi nhánh, giá đã kiểm tra, loại sản phẩm |
| Ghi | SUM(SoLuong × DonGia) trừ GiamGia, lưu đơn giá từng dòng | MaHD và chi tiết bất biến qua quyền EXECUTE |
| Trừ kho | Khóa (MaCN, MaHM), SoLuongTon ≥ SoLuong | Số dòng cập nhật phải bằng số loại sản phẩm |
| Chốt | B nhận MaHD trong giao dịch đang mở | Gói, điểm, tổng chi tiêu và hạng, hoặc hoàn tác tất cả |

Xem [d_ThanhToan](../../../sql/02_procs_d.sql). Ghi thường xuyên, mỗi lần chạm ít hàng. Khóa cập nhật trên yêu cầu và hội viên ngăn hai giao dịch cùng sử dụng trạng thái cũ. Thao tác trừ kho kiểm tra điều kiện ngay khi ghi. Hệ thống chỉ ghi đơn sau khi người dùng xác nhận thanh toán mô phỏng.

## D2 · Doanh thu tháng tại một chi nhánh

Quản lý chọn chi nhánh 1, từ 01/10 đến 31/10/2025. Đối chiếu tổng thực thu với bảng gốc bằng khoảng nửa mở để bao gồm mọi thời điểm ngày cuối.

```sql
SELECT SUM(TongTien) AS ThucThu FROM dbo.HOA_DON
WHERE MaCN=1 AND NgayLap>='20251001' AND NgayLap<'20251101'
OPTION (EXPAND VIEWS);

SELECT SUM(ThucThu) AS ThucThu FROM dbo.d_TheoNgay WITH(NOEXPAND)
WHERE MaCN=1 AND Ngay>='20251001' AND Ngay<'20251101';
```

Hai cách đều cho 1.785.600.000 đồng. Báo cáo theo mặt hàng dùng đơn giá lúc bán trước giảm giá. Ghép chi tiết rồi cộng tổng tiền đầu đơn sẽ đếm lặp đơn nhiều dòng. Tách hai tập kết quả giúp giữ đúng đơn vị tính. Với kỳ bất kỳ, API nhận ngày đầu và cuối, nhóm theo MaCN, trả cả số hóa đơn.

## D3 · Lấp đầy theo giờ

Quản lý chọn ngày 01/10/2025. [d_LapDay](../../../sql/03_reports_d.sql) tạo 24 mốc giờ tròn cho từng chi nhánh và LEFT JOIN để giữ cả giờ vắng. Ví dụ kiểm tra riêng nửa đêm:

```sql
DECLARE @T datetime2='2025-10-01T00:00:00';
SELECT COUNT(*) AS SoNguoi FROM dbo.CHECK_IN
WHERE MaCN=1 AND ThoiGianVao<=@T AND (ThoiGianRa IS NULL OR ThoiGianRa>@T);
```

Trả MaCN, giờ, số người, sức chứa và phần trăm. Trong mẫu có 225 phiên tại chi nhánh 1, sức chứa 100, tương ứng 225%. Lọc theo tháng vào sẽ bỏ sót người đến từ hôm trước. Chỉ mục trên thời gian ra giúp loại phiên đã kết thúc, hiệu quả phụ thuộc vị trí mốc trong lịch sử.
