import { usePhien } from "../main.jsx";
import { so, tien, useTai } from "../lib.js";
import { Hang, Tai, ThanhDon, Trang } from "../ui.jsx";
import { BangGoi, LichSuDiem } from "./HoiVien.jsx";

export default function CuaToi() {
  const { MaHV } = usePhien();
  const t = useTai("hoi-vien", { MaHV });
  return <Tai t={t}>{([[h], goi]) => (
    <Trang tieuDe={h.HoTen} phai={<Hang hang={h.Hang} />}>
      <p className="so-lon">{tien(h.TongChiTieu)}<small>chi tiêu trong năm, {so(h.DiemTichLuy)} điểm tích lũy</small></p>
      <ThanhDon chiTieu={h.TongChiTieu} hang={h.Hang} />
      <h2>Gói đang dùng</h2><BangGoi goi={goi} />
      <h2>Lịch sử điểm</h2><LichSuDiem MaHV={MaHV} />
    </Trang>
  )}</Tai>;
}
