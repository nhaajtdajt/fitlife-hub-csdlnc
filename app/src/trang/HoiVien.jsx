import { useState } from "react";
import { useNavigate, useSearchParams } from "react-router-dom";
import { usePhien } from "../main.jsx";
import { homNay, ngay, ngayGio, so, tien, useTai } from "../lib.js";
import { Bang, ChonO, Hang, Hop, Loai, MaQR, O, Tab, Tai, ThanhDon, TimHoiVien, Trang, useGoi } from "../ui.jsx";

export function BangGoi({ goi }) {
  const [qr, datQR] = useState(null);
  return (
    <>
      <Bang dong={goi} khoa={(g) => g.MaGHV} trong="Chưa có gói nào còn hiệu lực." cot={[
        { ten: "Gói", o: (g) => g.TenSanPham },
        { ten: "Loại", o: (g) => <Loai loai={g.LoaiHangMuc} /> },
        { ten: "Dùng được", o: (g) => `${ngay(g.NgayKichHoat)} đến ${ngay(g.NgayHetHan)}` },
        { ten: "Còn lại", phai: true, o: (g) => (g.SoBuoiConLai == null ? "Không giới hạn" : `${g.SoBuoiConLai} buổi`) },
        { ten: "Mã gói", phai: true, o: (g) => <button className="nut-chu" onClick={() => datQR(g)}>{g.MaGHV}, xem QR</button> },
      ]} />
      {qr && <Hop tieuDe={qr.TenSanPham} dong={() => datQR(null)}><div className="qr"><MaQR ma={qr.MaGHV} /><p>Mã gói <b>{qr.MaGHV}</b></p><p>{qr.LoaiHangMuc === "PT" ? "Gói PT dùng để đặt lịch, không quét vào cổng được." : `Quét ở cổng đến hết ngày ${ngay(qr.NgayHetHan)}.`}</p></div></Hop>}
    </>
  );
}

export function LichSuDiem({ MaHV }) {
  const t = useTai("hoi-vien/lich-su-diem", { MaHV });
  return <Tai t={t}>{([ds]) => <Bang dong={ds} khoa={(d) => d.MaHD} trong="Chưa có hóa đơn nào." cot={[
    { ten: "Lúc", o: (d) => ngayGio(d.NgayLap) }, { ten: "Hóa đơn", o: (d) => d.MaHD }, { ten: "Thực thu", phai: true, o: (d) => tien(d.TongTien) }, { ten: "Điểm", phai: true, o: (d) => "+" + so(d.Diem) },
  ]} />}</Tai>;
}

function MauHoiVien({ hv, xong }) {
  const { MaNV } = usePhien();
  const [goi, dang] = useGoi();
  const gui = async (e) => {
    e.preventDefault();
    const f = new FormData(e.target), g = (k) => f.get(k).trim();
    const chung = { HoTen: g("HoTen"), SDT: g("SDT"), Email: g("Email") || null };
    const kq = hv
      ? await goi("PATCH", "hoi-vien/cap-nhat", { MaHV: hv.MaHV, ...chung }, "Đã lưu thông tin hội viên.")
      : await goi("POST", "hoi-vien/dang-ky", { ...chung, CCCD: g("CCCD"), GioiTinh: g("GioiTinh"), NgaySinh: g("NgaySinh"), MaNV }, (k) => `Đã đăng ký, mã hội viên ${k[0][0].MaHV}.`);
    if (kq) xong(hv ? hv.MaHV : kq[0][0].MaHV);
  };
  return (
    <form className="mau" onSubmit={gui}>
      <O nhan="Họ tên" name="HoTen" defaultValue={hv?.HoTen} required maxLength={100} />
      <O nhan="Số điện thoại" name="SDT" defaultValue={hv?.SDT} required pattern="0[0-9]{9}" title="10 chữ số, bắt đầu bằng 0" inputMode="numeric" />
      <O nhan="Email" name="Email" type="email" defaultValue={hv?.Email ?? ""} maxLength={100} goiY="Có thể để trống." />
      {!hv && <>
        <O nhan="CCCD" name="CCCD" required pattern="[0-9]{12}" title="12 chữ số" inputMode="numeric" />
        <ChonO nhan="Giới tính" name="GioiTinh" ds={["Nam", "Nữ", "Khác"].map((x) => [x, x])} />
        <O nhan="Ngày sinh" name="NgaySinh" type="date" required max={homNay(-1)} />
      </>}
      <button className="nut" disabled={dang}>{hv ? "Lưu thông tin" : "Đăng ký hội viên"}</button>
    </form>
  );
}

export default function HoiVien() {
  const [sp, datSp] = useSearchParams();
  const [hv, dat] = useState(null);
  const [hop, datHop] = useState(null);
  const [tab, datTab] = useState("goi");
  const [lan, tang] = useState(0);
  const di = useNavigate();
  const ma = sp.get("ma");
  const xem = (m) => { datHop(null); datSp({ ma: String(m) }); tang((n) => n + 1); };
  return (
    <Trang tieuDe="Hội viên" phai={<button className="nut nhat" onClick={() => datHop("moi")}>Đăng ký hội viên mới</button>}>
      <TimHoiVien key={lan} tuDong={ma} xong={(h) => { dat(h); datTab("goi"); if (String(h.MaHV) !== ma) datSp({ ma: String(h.MaHV) }, { replace: true }); }} />
      {hv ? (
        <article>
          <div className="hv-dau">
            <div>
              <h2>{hv.HoTen}</h2>
              <Hang hang={hv.Hang} />
              <dl className="tt">
                <div><dt>Mã hội viên</dt><dd>{hv.MaHV}</dd></div><div><dt>Điện thoại</dt><dd>{hv.SDT}</dd></div>
                <div><dt>Email</dt><dd>{hv.Email ?? "Chưa có"}</dd></div><div><dt>Đăng ký tại</dt><dd>{hv.TenCN}, {ngay(hv.NgayDangKy)}</dd></div>
              </dl>
              <div className="hang-nut">
                <button className="nut" onClick={() => di("/ban-hang?hv=" + hv.MaHV)}>Bán gói cho hội viên này</button>
                <button className="nut nhat" onClick={() => datHop("sua")}>Sửa thông tin</button>
              </div>
            </div>
            <div className="hv-don">
              <p className="so-lon">{tien(hv.TongChiTieu)}<small>chi tiêu trong năm, {so(hv.DiemTichLuy)} điểm tích lũy</small></p>
              <ThanhDon chiTieu={hv.TongChiTieu} hang={hv.Hang} />
            </div>
          </div>
          <Tab chon={tab} dat={datTab} ds={[["goi", "Gói còn hiệu lực"], ["diem", "Lịch sử điểm"]]} />
          {tab === "goi" ? <BangGoi goi={hv.goi} /> : <LichSuDiem MaHV={hv.MaHV} />}
        </article>
      ) : <p className="trong">Tìm hội viên để xem hạng, điểm và các gói đang dùng. Dữ liệu mẫu có mã từ 1 đến 120.000, ví dụ 60030.</p>}
      {hop && <Hop tieuDe={hop === "moi" ? "Đăng ký hội viên mới" : "Sửa thông tin hội viên"} dong={() => datHop(null)}><MauHoiVien hv={hop === "sua" ? hv : null} xong={xem} /></Hop>}
    </Trang>
  );
}
