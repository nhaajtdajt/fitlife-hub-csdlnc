# GĐ2 Module B — Sinh dữ liệu và đo hiệu năng

Bước 2.4 và 2.5, issue #60, #64.

## 1. Dữ liệu

Tự viết bằng T-SQL, không dùng công cụ ngoài: cùng seed và ngày tham chiếu thì ra cùng dữ liệu.

| Bảng | Số dòng | Script |
|---|---|---|
| `HOI_VIEN` | 120.000 | [06_seed_b.sql](../../../sql/06_seed_b.sql) |
| `HANG_MUC_CUNG_CAP` | 30 gói + 5 sản phẩm | như trên + 07 |
| `GOI_HOI_VIEN` | 251.850 (690/ngày × 365) | 06_seed_b.sql |
| `HOA_DON` | 511.000 (1.400/ngày × 365) | [07_seed_hoa_don_b.sql](../../../sql/07_seed_hoa_don_b.sql) |
| `CHI_TIET_HOA_DON` | 525.600 | như trên |

Hóa đơn sinh từ chính các gói đã tạo; chi tiêu, điểm, hạng tính từ hóa đơn. Vì vậy ba bảng khớp nhau, không có số bịa riêng.

[05_seed_b.test.sql](../../../sql/tests/05_seed_b.test.sql) kiểm tra: khóa ngoại và `CHECK`, R11, R12, R13, tổng tiền khớp chi tiết, không mua trước ngày đăng ký, người lập hóa đơn đúng chi nhánh ngày đó. Kết quả: 0 lỗi ở mọi mục.

**Lệch với giả định G10:** dữ liệu ra khoảng 92% Silver, 5% Gold, 3% Platinum, không phải 70/25/5. Với bảng giá mẫu và ~690 gói/ngày thì tổng doanh thu không đủ để 30% trong 120.000 hội viên tiêu từ 20 triệu/năm. Giữ kết quả tính được, không chỉnh cho khớp. Muốn đạt 70/25/5 thì nhóm phải đổi ngưỡng hạng hoặc giả định giá.

## 2. Cách đo

- Máy: i5-12500H, 8 GB RAM. SQL Server 2025 LocalDB, compatibility level 160 (mức của SQL Server 2022). **Nên chạy lại trên SQL Server 2022 Express của nhóm trước khi nộp**, số ms sẽ khác.
- Bảng `HOA_DON` dùng thiết kế cuối của D: phân vùng theo tháng, clustered theo `NgayLap`.
- Mỗi truy vấn chạy 1 lần làm nóng bộ đệm, 11 lần lấy trung vị thời gian. Thời gian đo ở phía gọi. **Logical reads** (số trang 8 KB phải đọc) ít phụ thuộc máy hơn nên là số chính để so.
- Kết quả gốc: [ket-qua.txt](img/ket-qua.txt). Mỗi trường hợp có file `.txt` (STATISTICS IO, TIME), `.sqlplan` (mở bằng SSMS) và `.png`. Ảnh PNG do [b_ve_plan.py](../../../sql/benchmark/b_ve_plan.py) vẽ tóm tắt từ `.sqlplan`, không phải ảnh chụp SSMS.

## 3. KB-B1 — Xét hạng

| Phương án | Logical reads | Thời gian |
|---|---|---|
| Cộng lại hóa đơn trong năm | 7.437 | 23,97 ms |
| Cộng lại, có chỉ mục `(MaHV, NgayLap)` | 28 | 0,24 ms |
| **Cộng dồn** | **3** | **0,21 ms** |

| Cộng lại | Cộng dồn |
|---|---|
| ![](img/B1-1-cong-lai.png) | ![](img/B1-3-cong-don.png) |

Plan cách cũ ghi "Clustered Index **Seek**" nhưng không nhanh: seek chỉ tìm tới ngày 1/1, sau đó vẫn đọc gần hết hóa đơn trong năm để lọc ra 9 hóa đơn của hội viên. Đề mô tả hiện trạng là cộng 12 tháng; nhóm đo theo năm dương lịch để cùng kết quả với cách mới. Cộng 12 tháng chỉ có thể tốn bằng hoặc hơn.

### Thanh toán trọn vẹn qua `d_ThanhToan`

Mỗi trường hợp 200 hóa đơn, các quầy gửi liên tục không nghỉ.

| Phương án | Số quầy | Thành công | Trung vị | P95 | Hóa đơn/giây |
|---|---|---|---|---|---|
| Cộng lại | 1 | 200 | 24,6 ms | 26,4 ms | 40 |
| Cộng lại | 8 | **23** | 768 ms | 1.401 ms | 0,9 |
| Cộng lại, có chỉ mục | 1 | 200 | 0,7 ms | 0,9 ms | 1.257 |
| Cộng lại, có chỉ mục | 8 | 200 | 3,0 ms | 4,0 ms | 1.891 |
| **Cộng dồn** | 1 | 200 | **0,5 ms** | 0,8 ms | 1.423 |
| **Cộng dồn** | 8 | 200 | **2,3 ms** | 3,2 ms | 2.089 |

**177 hóa đơn hỏng là do deadlock (lỗi 1205):** quầy 1 vừa ghi hóa đơn của mình (đang khóa) rồi quét bảng, gặp hóa đơn chưa xong của quầy 2 nên phải đợi; quầy 2 cũng quét và đợi quầy 1. SQL Server phải hủy một bên. Có chỉ mục hoặc cộng dồn thì không ai đọc hóa đơn của người khác. Đây là thử tải dồn; với ~1.400 hóa đơn/ngày thì hiếm khi 8 quầy trùng nhau từng mili giây, nên không suy ra 88% hóa đơn thật sẽ hỏng.

### Job đầu năm

Tính lại 120.000 hội viên trên ~500.000 hóa đơn: 1,95 giây. Chạy cùng lúc với 8 quầy: 200/200 hóa đơn thành công, P95 12,7 ms. Sau toàn bộ phép đo, đối chiếu chi tiêu và điểm với hóa đơn: **0 hội viên lệch**.

## 4. KB-B2 — Tra cứu

| `b_TraCuuHoiVien` theo SĐT | Logical reads | Thời gian |
|---|---|---|
| Không có chỉ mục theo hội viên | 989 | 10,57 ms |
| Chỉ mục `(MaHV, NgayHetHan)` | 15 | 0,24 ms |
| **Thêm cột `INCLUDE`** | **12** | 0,26 ms |

| Không chỉ mục | Có chỉ mục |
|---|---|
| ![](img/B2-1-khong-index.png) | ![](img/B2-3-index-bao-phu.png) |

Kiểu tham số khi tìm theo SĐT, cùng dùng chỉ mục `UNIQUE(SDT)`:

| Tham số | Plan | Logical reads | Thời gian |
|---|---|---|---|
| `NVARCHAR` | Scan | 300 | 7,45 ms |
| `VARCHAR` | Seek | 2 | 0,23 ms |

Cột `SDT` là `CHAR`; so với `NVARCHAR` thì SQL Server đổi kiểu cả cột nên không tìm nhanh được. Thủ tục khai báo tham số `VARCHAR` để tránh việc này dù web gửi kiểu gì.

`b_SapHetHan` gần như không đổi khi có chỉ mục (2.830 → 2.734 trang, 25,8 → 23,6 ms) vì phải đọc hội viên của cả một chi nhánh. Với 12 lần/ngày thì chấp nhận.

## 5. KB-B3 — Phân bổ hạng

| Phương án | Logical reads | Thời gian |
|---|---|---|
| Tính hạng từ hóa đơn | 7.734 | 120,65 ms |
| **Đếm cột `Hang` lưu sẵn** | **1.848** | **18,58 ms** |
| Đếm, có chỉ mục `(Hang)` | 300 | 17,03 ms |

Lưu sẵn `Hang` đã nhanh hơn ~6 lần. Chỉ mục giảm số trang nhưng thời gian gần như không đổi vì vẫn phải đếm 120.000 dòng, nên không tạo.

## 6. Chạy lại

Cần script của module D (hiện ở PR #85, chưa có trên `main`). `06_seed_a.sql` của A chỉ chạy trên database tên `FitLife_A59_*`, nên database đo đặt tên `FitLife_A59_B_Bench`. Thứ tự:

1. `01_tables_a.sql`; đặt các `SESSION_CONTEXT` theo [sinh-du-lieu.md](../a/sinh-du-lieu.md) (bộ `Realistic`, `A.ReferenceDate` = hôm nay); `06_seed_a.sql`.
2. `01_tables_b.sql`, `01_tables_d.sql`, `02_procs_b.sql`, `02_procs_d.sql`.
3. `06_seed_b.sql`, `07_seed_hoa_don_b.sql`, `tests/05_seed_b.test.sql`.
4. `04_optimize_d.sql`, rồi đo (khoảng 1 phút; script tự tạo chỉ mục của B):

```powershell
powershell -ExecutionPolicy Bypass -File sql/benchmark/b_benchmark.ps1 -Server ".\SQLEXPRESS" -Database FitLife_A59_B_Bench
```

Dữ liệu mẫu phụ thuộc ngày chạy: sang năm mới thì chạy `EXEC dbo.b_ResetHangDauNam` hoặc sinh lại.
