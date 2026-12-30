import { useAction } from "../hooks/useAction.js";
import { so } from "../lib/format.js";
import { ngay } from "../lib/dates.js";
import { Page } from "../components/Page.jsx";
import { jobApi } from "../api/job.api.js";

const viec = [
  [
    jobApi.completeAppointments,
    "Hoàn thành lịch PT tới giờ",
    "Mỗi phút. Lịch đã tới giờ chuyển sang hoàn thành và gói bị trừ đúng một buổi, kể cả khi hội viên không đến.",
    (k) =>
      `Hoàn thành ${so(k.SoLichHoanThanh)} lịch, ${so(k.SoLichLoi)} lịch lỗi, ${so(k.CanDoiSoatThangCu)} lịch tháng cũ cần đối soát.`,
  ],
  [
    jobApi.closeExpiredVisits,
    "Đóng phiên quên quét ra",
    "Mỗi phút. Sau giờ đóng cửa, phiên còn mở được đóng tại đúng giờ đóng cửa của ngày đó.",
    (k) => `Đã đóng ${so(k.SoPhienDong)} phiên.`,
  ],
  [
    jobApi.syncBranches,
    "Đồng bộ chi nhánh nhân viên",
    "0 giờ hằng ngày. Lần điều chuyển đến ngày hiệu lực được cập nhật vào chi nhánh hiện tại.",
    (k) => `Ngày ${ngay(k.NgayDongBo)}: cập nhật ${so(k.SoDongThayDoi)} nhân viên.`,
  ],
  [
    jobApi.resetTiers,
    "Tính lại hạng đầu năm",
    "0 giờ ngày 1/1. Tính chi tiêu và hạng từ hóa đơn của năm hiện tại, điểm giữ nguyên. Chạy lại lúc nào cũng ra cùng kết quả.",
    (k) => `Đã sửa ${so(k.SoHoiVienDaSua)} hội viên.`,
  ],
];
export default function JobsPage() {
  const [goi, dang] = useAction();
  return (
    <Page
      tieuDe="Tác vụ định kỳ"
      moTa="Khi triển khai, bộ lập lịch của máy chủ chạy các tác vụ này. Ở bản demo có thể chạy tay."
    >
      <ul className="viec">
        {viec.map(([action, ten, mo, xong]) => (
          <li key={ten}>
            <div>
              <h2>{ten}</h2>
              <p>{mo}</p>
            </div>
            <button className="nut nhat" disabled={dang} onClick={() => goi(action, {}, (k) => xong(k[0][0]))}>
              Chạy ngay
            </button>
          </li>
        ))}
      </ul>
    </Page>
  );
}
