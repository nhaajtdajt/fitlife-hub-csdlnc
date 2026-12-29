# Module A · Chi nhánh, nhân sự và hoa hồng PT

**Nguyễn Phúc Hậu · 23120252** — Giai đoạn 2. Bản nháp dài hơn của Hậu, kèm bảng nghiệm thu, ở [PR #93](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/pull/93).

## Phân tích

Module A giải **vấn đề 5**: PT chuyển chi nhánh trong tháng thì hoa hồng bị tính sai. Nguyên nhân là hệ thống cũ chỉ lưu chi nhánh hiện tại của nhân viên, trong khi hoa hồng phụ thuộc chi nhánh **tại ngày dạy**. Ba [kịch bản](../gd2/a/kich-ban.md): tính hoa hồng tháng (~24 lần/tháng), điều chuyển (~10 lần/tháng), xem nhân viên của chi nhánh.

## Thiết kế

- `LICH_SU_CONG_TAC` lưu từng giai đoạn công tác theo khoảng ngày. Điều chuyển ngày D thì giai đoạn cũ kết thúc D, giai đoạn mới bắt đầu D+1.
- `HOA_HONG_CHI_NHANH` lưu mức hoa hồng theo khoảng ngày, nên tính lại tháng cũ luôn ra cùng kết quả.
- `NHAN_VIEN.MaCNHienTai` là bản lưu sẵn để xem nhanh, được job đầu ngày đồng bộ từ lịch sử.

Kiểu dữ liệu và ràng buộc: [thiết kế vật lý](../gd2/a/thiet-ke-vat-ly.md).

## Cài đặt

- `a_TinhHoaHong` tra chi nhánh và mức tại từng ngày dạy, tách riêng buổi có dữ liệu bất thường thay vì cộng nhầm.
- `a_DieuChuyenPT` từ chối nếu còn lịch PT đã đặt từ ngày mai ở chi nhánh cũ. Thủ tục này và việc đặt lịch của module C dùng chung một khóa theo mã PT, nên hai bên không thể cùng thành công rồi để lại lịch sai chi nhánh ([giao thức khóa](../gd2/a/protocol-a-c.md)).
- [Thủ tục quản lý](../../sql/06_admin_procs_a.sql) cho web: tiếp nhận, sửa hồ sơ và lương, nghỉ việc, sửa chi nhánh, đổi mức hoa hồng từ ngày mai.
- Chỉ mục `IX_A_LSCT_BaoPhu` và `IX_A_NHAN_VIEN_ChiNhanh`.

## Đánh giá

Trên 3.780 buổi dạy của tháng 11/2026, tính theo chi nhánh hiện tại sai 1.998 buổi của 60 PT, thiếu **43.560.000 đ** so với cách đúng. Báo cáo hoa hồng cả tháng giảm từ 793.400 còn 567.120 trang nhờ chỉ mục bao phủ. Tra một lần thì chỉ mục không nhanh hơn vì bảng chỉ có 1.000 dòng. [Số đo đầy đủ](../gd2/a/do-hieu-nang.md).

## Hạn chế

Không lưu lịch sử lương, theo phạm vi đã chốt ở GĐ1. Báo cáo toàn hệ thống mất khoảng 1 giây vì kiểm tra từng buổi.
