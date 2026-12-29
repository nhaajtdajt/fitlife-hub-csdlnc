# Module C · Check-in, lịch hẹn PT và đánh giá HLV

**Ngô Gia An · 23120205** — Giai đoạn 2, phần cơ sở dữ liệu

## Phân tích

Cổng xử lý khoảng 25.000 lượt vào mỗi ngày theo giả định GĐ1. Đường tra quyền chỉ cần mã gói và loại hàng mục. Quét ra cần tìm mọi phiên mở của hội viên. Với PT, số lượt xem lịch ước khoảng 14.500 mỗi ngày so với 2.900 lượt đặt. Một khung nhìn thấy lúc tra cứu có thể bị người khác lấy trước lúc ghi. [Ba kịch bản, tần suất và ma trận R/W](../gd2/c/kich-ban.md) phân tích hai rủi ro này và tác vụ hoàn thành lịch.

## Thiết kế và cài đặt

Ba quan hệ CHECK_IN, LICH_HEN_PT, DANH_GIA_HLV giữ cấu trúc GĐ1. Chọn khóa chính toàn bảng cho log, phân vùng theo tháng vào cổng và chỉ mục lọc cho phiên mở. Chỉ mục duy nhất trên PT, ngày và giờ của lịch chưa hủy bảo vệ khung giờ. Thủ tục đặt khóa theo nhân viên và hội viên để kiểm tra công tác, lịch từ các gói khác và số buổi còn trống. Tới giờ tập, một giao dịch xử lý một lịch và trừ buổi đúng gói. [Bảng thuộc tính, ràng buộc và mã cài đặt](../gd2/c/giai-phap.md) · [Thứ tự chạy](../gd2/c/README.md).

## Đánh giá giải pháp

Trên SQL Server 2022 với dữ liệu mô phỏng A/B, tìm phiên mở giảm từ 536 xuống 2 logical reads, tìm giờ bận của một PT từ 315 xuống 2. Phân vùng tháng chỉ giảm từ 233 xuống 230, chưa thấy cải thiện thời gian. Hai yêu cầu tranh cùng khung chỉ ghi một lịch. Với 640 lượt tra quyền qua 16 kết nối, p95 là 3,84 ms và không ghi nhận lỗi. [Kết quả và bằng chứng](../gd2/c/giai-phap.md) giới hạn ở phép đo SQL độc lập.

Trên [bộ kiểm thử mở rộng](../gd2/c/benchmark.md) có 2 triệu phiên, 260.000 lịch và 100.000 đánh giá, truy vấn hiện diện giảm từ 15.625 xuống 35 lượt đọc nhờ chỉ mục theo chi nhánh và giờ ra. Báo cáo của D và truy vấn C cùng đếm 833 phiên tại mốc thử. Chỉ phân vùng theo tháng chưa giúp giảm độ trễ trong mẫu đo.

Tại 256 kết nối, 334/4.096 lượt tra quyền mất ít nhất 50 ms. Thử đưa 10.001 yêu cầu vào cùng lúc qua tối đa 16 kết nối, tra theo lô 1.024 mã và trả chuỗi quyền cho kết quả hoàn toàn dưới 50 ms trong 12/20 đợt kiểm tra lặp. Đây là kết quả trước tối ưu bổ sung. Kiểm thử ghi với 32 kết nối trong 60 giây xác nhận 195.374 giao dịch thành công, p95 là 17,937 ms.

Với [indexed view và RPC](../gd2/c/nfr.md), 120/120 đợt có 10.001 mã sẵn sàng đồng thời đều trả quyền dưới 50 ms, cao nhất 37,768 ms. Mỗi đợt chia làm 6 lô trên 6 kết nối, tính cả thời gian xếp hàng. Kết quả giới hạn ở đường đọc quyền.

## Phạm vi còn lại

Đã [thử ghép SQL A–D](../gd2/c/README.md) với 13 bảng, thanh toán và tạo gói, quét mã, đặt lịch, chặn điều chuyển vướng lịch và đối chiếu 24 mốc lấp đầy. Cần đo lại khi có tải ghi cùng lúc và kết nối từ nhiều chi nhánh. Web đã ghép sau đó ([app/README.md](../../app/README.md)), chưa đo hiệu năng toàn API. Phần tự đánh giá cá nhân và đánh giá nhóm sẽ bổ sung khi cả nhóm tổng kết.
