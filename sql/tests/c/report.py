"""Render the saved measurements, without requiring SQL Server."""

import json
from pathlib import Path
from statistics import median

root = Path(__file__).resolve().parents[3] / "docs/gd2/c"


def read(name):
    return json.loads((root / "img/large" / f"{name}.json").read_text())


plans = read("metrics")
load = read("load")
burst = read("burst")
repeat = read("repeat")
out = [
    """# Kiểm chứng tải SQL Server · Module C

**Kết quả trước khi cài script 07.** Xem [kiểm chứng tra quyền mới](nfr.md) cho cấu hình đã tối ưu. Tất cả lượt đo trả kết quả đúng, nhưng một số vượt ngưỡng. Thời gian phía client bao gồm driver và truyền dữ liệu. Chưa đo API. Đề đặt mục tiêu dưới 50 ms cho tra quyền, không quy định p95. Vì vậy cần xem cả số lượt ≥50 ms.

## Dữ liệu và thiết bị

SQL Server Developer 16.0.4335.5, 8 CPU logic, khoảng 3 GiB bộ nhớ SQL nhận diện trong Docker amd64 trên Mac arm64. Đồng hồ nghiệp vụ cố định 19:00 ngày 15/12/2026. [Script sinh](../../../sql/tests/c/large.sql) dùng A/B mô phỏng có 120.000 hội viên, 200.000 gói, 12 chi nhánh và 520 PT. Đã kiểm tra FK, công tác, hạn gói, trùng lịch hội viên và số dư PT.

- 2.000.000 phiên trong 80 ngày, 25.000/ngày, 40% vào khung cao điểm, 10.000 phiên mở. Tháng 9–12 lần lượt có 100.000, 775.000, 750.000 và 375.000 phiên. Hai triệu là quy mô thử thêm. Đề yêu cầu ít nhất 70.000 dòng mỗi bảng minh họa.
- 260.000 lịch gồm 235.293 hoàn thành, 17.334 hủy, 7.373 đã đặt. Có 100.000 đánh giá. Phân phối được tạo theo công thức, không dùng để dự báo hành vi khách hàng.

## Đối chứng trên cùng dữ liệu

[Script](../../../sql/tests/c/large.py) tạm gỡ UX_C_PT trong giao dịch riêng rồi rollback. Đo lần lượt trước tối ưu, sau script 02 và sau khi thêm IX_C_CN_Ra ở script 06. Bước giữa chỉ đo hai truy vấn báo cáo. Mỗi câu làm nóng một lần rồi lấy trung vị 5 lần từ actual plan. Các kết quả truy vấn khớp giữa các phương án. Đơn vị mỗi ô lần lượt là logical reads / CPU ms / elapsed ms. Giá trị 0 ms do độ phân giải.

| Truy vấn và ảnh | Ban đầu | Sau 02 | Sau 02 + 06 |
|---|---:|---:|---:|"""
]
for k, label in zip(
    plans["before"],
    [
        "Tra quyền",
        "Phiên mở",
        "Khung PT",
        "Lịch gói",
        "Đến giờ",
        "Phiên vào tháng 11",
        "Hiện diện lúc 19h",
    ],
    strict=True,
):
    vals = []
    for phase in ("before", "partition", "after"):
        v = plans[phase].get(k)
        vals.append(
            " / ".join(str(median(col)) for col in zip(*v["samples"])) if v else "—"
        )
    out.append(f"| [{label}](img/large/{k}.png) | " + " | ".join(vals) + " |")
out.append("""
Cả hai plan sau phân vùng đều chỉ đọc partition 4 cho tháng 11. Phân vùng riêng giảm ít lượt đọc và không cải thiện elapsed trong lần đo này. Chỉ mục bổ sung theo MaCN, ThoiGianRa giảm mạnh số trang phải đọc khi đếm phiên hiện diện. Đổi lại mỗi lần vào/ra phải cập nhật thêm chỉ mục. Chưa tách riêng chi phí ghi của chỉ mục này. [Số liệu và 16 plan](img/large/metrics.json).

## Tải từng giao dịch

[stress.py](../../../sql/tests/c/stress.py) dùng kết nối đã mở, mỗi client chờ xong mới gửi lượt tiếp theo. Đỉnh client là số lệnh chồng thời gian phía Python. Đỉnh SQL lấy mẫu sys.dm_exec_requests cách nhau ít nhất 10 ms, gồm lệnh đang chờ và có thể bỏ lỡ đỉnh ngắn. p95 và cực đại tính theo ms. Gói thường là Gym/Yoga, vé là Spa/vé lượt. Hai loại vào cổng đều chạy C_Vao đến COMMIT, đối chiếu số dòng và lượt vé trước khi dọn riêng dữ liệu đo.

| Loại | Client / đỉnh SQL | Lượt | p95 | Max | ≥50 ms | Lỗi |
|---|---:|---:|---:|---:|---:|---:|""")
for r in load[:-1]:
    name = {"lookup": "Tra quyền", "entry": "Vào thường", "ticket": "Vào trừ vé"}[
        r["op"]
    ]
    out.append(
        f"| {name} | {r['peak_client']} / {r['peak_sampled_sql']} | {r['requests']} | {r['p95']} | {r['max']} | {r['ge50']} | {r['errors']} |"
    )
r = load[-1]
out.append(f"""
**Chạy liên tục** với 32 kết nối trong {r["seconds"]} giây ghi thành công {r["committed"]} phiên Gym/Yoga, trung bình {r["per_s"]} lượt/giây. p95 {r["p95"]} ms, p99 {r["p99"]} ms, cực đại {r["max"]} ms. Có {r["ge50"]} lượt từ 50 ms, {r["errors"]} lỗi. Mẫu một phút chưa đại diện ba giờ cao điểm. Các đợt ngắn dao động mạnh. [Chi tiết từng mức và mỗi khoảng 10 giây](img/large/load.json).

## Đợt 10.001 yêu cầu cùng đến

[burst.py](../../../sql/tests/c/burst.py) đặt 10.001 mã sẵn sàng cùng thời điểm rồi dùng tối đa 16 kết nối. Đo từ lúc bắt đầu chung đến khi client kiểm tra xong kết quả từng lô, gồm thời gian chờ. Không có 10.001 truy vấn SQL chạy đồng thời. Đây là phép thử chỉ đọc. C_TraQuyenLoat dùng cùng C_Quyen, có thể trả chi tiết hoặc một chuỗi 1/0 theo thứ tự mã. Chế độ gọn không cung cấp lý do từ chối. C_Vao vẫn phải kiểm tra lại trong giao dịch. Không suy ra độ trễ của các yêu cầu đến rải rác phải đợi gom lô.

| Phản hồi | Mã/lệnh | Lệnh SQL | p95 của 3 đợt (ms) |
|---|---:|---:|---|""")
for i in range(0, len(burst), 3):
    rows = burst[i : i + 3]
    r = rows[0]
    out.append(
        "| "
        + ("Gọn" if r["compact"] else "Chi tiết")
        + f" | {r['batch_size']} | {r['calls']} | "
        + " / ".join(str(t["including_queue"]["p95"]) for t in rows)
        + " |"
    )
out.append("""
[So sánh ban đầu](img/large/burst.json) dùng mã hợp lệ. [Kiểm tra lặp](img/large/repeat.json) dùng lô gọn 1.024 mã. Đợt hỗn hợp có 60% Gym/Yoga, 20% vé và 20% PT hoặc hết hạn bị từ chối đúng quy tắc. Mọi chuỗi đều được kiểm tra từng vị trí.

| Dữ liệu | Đợt hoàn toàn dưới 50 ms | Tổng mã ≥50 ms | Max (ms) |
|---|---:|---:|---:|""")
for flag in (False, True):
    a = [x["including_queue"] for x in repeat if x["mixed"] == flag]
    out.append(
        "| "
        + ("Hỗn hợp" if flag else "Gym/Yoga")
        + f" | {sum(x['ge50'] == 0 for x in a)}/{len(a)} | {sum(x['ge50'] for x in a)} | {max(x['max'] for x in a)} |"
    )
out.append("""
## Ghép với D

[Kiểm thử](../../../sql/tests/c/check_cd.py) dùng SQLCMD tạo 13 bảng từ C, D tại [PR #85](https://github.com/nhaajtdajt/fitlife-hub-csdlnc/pull/85) và A/B mô phỏng. d_LapDay đếm đúng phiên qua tháng, loại phiên ra đúng T và cho phép tỷ lệ 101%. Trên bộ lớn, D và C_HienDien cùng trả 833 phiên tại CN1 lúc 19h. Sức chứa giả lập 100 và phân phối dồn giờ khiến tỷ lệ 833%, không phải số thực tế. [Log chạy](img/large/integration.txt).

Khi ghép, dùng 06_reporting_c.sql thay cho IX_C_Demo trong demo D. Không chạy d_setup.sql và d_seed.sql của demo D lên CSDL chung vì log demo thiếu MaGHV và ThietBiVao. D gọi sp_CapNhatDiemHang chỉ với MaHD, khác chữ ký bốn tham số trong phân công. B và D cần thống nhất trước khi xác nhận D1/B1. Cũng cần thống nhất giờ Việt Nam vì D dùng SYSDATETIME và C dùng UTC+7.
""")
(root / "benchmark.md").write_text("\n".join(out))
