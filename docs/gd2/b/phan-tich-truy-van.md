# GĐ2 Module B — Mẫu phân tích truy vấn

Bước 2.2, issue #52. Số đo ở [do-hieu-nang.md](do-hieu-nang.md), quyết định ở [giai-phap.md](giai-phap.md).

## Q1 — Xét hạng khi thanh toán (KB-B1, ~1.400 lần/ngày)

Cách cũ, đúng hiện trạng của đề nhưng tính theo năm dương lịch (quyết định số 4):

```sql
SELECT SUM(TongTien) FROM HOA_DON WHERE MaHV = @MaHV AND NgayLap >= @DauNam AND NgayLap < @NamSau;
UPDATE HOI_VIEN SET TongChiTieu = @Tong, Hang = ... WHERE MaHV = @MaHV;
```

Cách mới:

```sql
UPDATE HOI_VIEN SET TongChiTieu = TongChiTieu + @TongTien, DiemTichLuy = DiemTichLuy + @TongTien / 100000, Hang = ...
WHERE MaHV = @MaHV;
```

| Mục | Cách cũ | Cách mới |
|---|---|---|
| Bảng | HOA_DON (R), HOI_VIEN (U) | HOI_VIEN (U) |
| Điều kiện lọc | `MaHV` (=), `NgayLap` (khoảng) | `MaHV` (=, khóa chính) |
| Cột dùng | `TongTien` | `TongChiTieu`, `DiemTichLuy`, `Hang` |
| Số dòng cần | vài hóa đơn trong ~500.000 | 1 |
| Nhận xét | Không có chỉ mục theo `MaHV` nên đọc mọi hóa đơn trong năm; càng cuối năm càng chậm | Chi phí không đổi theo số hóa đơn |

## Q2 — Tìm hội viên theo số điện thoại (KB-B2, ~2.000 lần/ngày)

```sql
SELECT MaHV FROM HOI_VIEN WHERE SDT = @SDT;
```

| Mục | Giá trị |
|---|---|
| Điều kiện lọc | `SDT` (=), duy nhất |
| Cột trả về | `MaHV` |
| Nhận xét | `UNIQUE(SDT)` đã tạo sẵn chỉ mục, không cần thêm. Nhưng tham số phải là `VARCHAR`/`CHAR`: truyền `NVARCHAR` thì SQL Server phải đổi kiểu cả cột và quét hết chỉ mục |

## Q3 — Gói còn hiệu lực của một hội viên (KB-B2 ~2.000 và đặt PT của C ~2.900 lần/ngày)

```sql
SELECT g.MaGHV, g.MaHM, m.TenSanPham, m.LoaiHangMuc, g.NgayKichHoat, g.NgayHetHan, g.SoBuoiConLai
FROM GOI_HOI_VIEN g JOIN HANG_MUC_CUNG_CAP m ON m.MaHM = g.MaHM
WHERE g.MaHV = @MaHV AND g.NgayHetHan >= @HomNay AND g.NgayKichHoat <= @HomNay
  AND (g.SoBuoiConLai IS NULL OR g.SoBuoiConLai > 0)
ORDER BY g.NgayHetHan, g.MaGHV;
```

| Mục | Giá trị |
|---|---|
| Điều kiện lọc | `MaHV` (=), `NgayHetHan` (khoảng), `NgayKichHoat`, `SoBuoiConLai` (lọc thêm) |
| Sắp xếp | `NgayHetHan`, `MaGHV` |
| Nhận xét | Khóa chính là `MaGHV` nên phải quét cả bảng. Ứng viên `(MaHV, NgayHetHan)`: cột so bằng đứng trước, cột khoảng đứng sau, và có sẵn thứ tự cần trả về |

## Q4 — Đếm theo hạng (KB-B3, ~1 lần/tuần)

```sql
SELECT Hang, COUNT(*) FROM HOI_VIEN GROUP BY Hang;
```

| Mục | Giá trị |
|---|---|
| Điều kiện lọc | Không, luôn đọc hết 120.000 dòng |
| Nhận xét | Ứng viên chỉ mục `(Hang)` nhỏ hơn bảng, nhưng truy vấn quá hiếm còn `Hang` nằm trên đường ghi của KB-B1 |

## Q5 — Các truy vấn ít dùng

| Truy vấn | Điều kiện lọc | Tần suất | Nhận xét |
|---|---|---|---|
| `b_LichSuDiem` | `HOA_DON.MaHV` (=) | ~50/ngày | Không có chỉ mục theo `MaHV` nên quét bảng của D; cân nhắc cùng Q1 |
| `b_SapHetHan` | `HOI_VIEN.MaCN` (=), gói Gym/Yoga còn hạn | 12/ngày | Lấy ~1/12 hội viên nên quét là hợp lý |
| `b_ResetHangDauNam` | `HOA_DON.NgayLap` từ đầu năm | 1/năm | Chỉ mục clustered theo `NgayLap` của D giúp chỉ đọc hóa đơn năm mới, lúc 00:00 gần như rỗng |
