import { StrictMode, createContext, useContext, useMemo, useState } from "react";
import { createRoot } from "react-dom/client";
import { BrowserRouter, Navigate, NavLink, Route, Routes, useNavigate } from "react-router-dom";
import { BarChart3, Building2, CalendarDays, Cog, DoorOpen, Gauge, HeartHandshake, LogOut, Package, QrCode, ReceiptText, ShoppingCart, Tag, UserRound, Users } from "lucide-react";
import "@fontsource/be-vietnam-pro/400.css";
import "@fontsource/be-vietnam-pro/500.css";
import "@fontsource/be-vietnam-pro/600.css";
import "@fontsource/barlow-semi-condensed/600.css";
import "@fontsource/barlow-semi-condensed/700.css";
import "./style.css";
import { useTai } from "./lib.js";
import { ChonO, KhungBao, Tai, TimHoiVien } from "./ui.jsx";
import HoiVien from "./trang/HoiVien.jsx";
import BanHang from "./trang/BanHang.jsx";
import HoaDon from "./trang/HoaDon.jsx";
import Cong from "./trang/Cong.jsx";
import LichPT from "./trang/LichPT.jsx";
import Kho from "./trang/Kho.jsx";
import DanhMuc from "./trang/DanhMuc.jsx";
import ChamSoc from "./trang/ChamSoc.jsx";
import NhanSu from "./trang/NhanSu.jsx";
import ChiNhanh from "./trang/ChiNhanh.jsx";
import BaoCao from "./trang/BaoCao.jsx";
import TacVu from "./trang/TacVu.jsx";
import HieuNang from "./trang/HieuNang.jsx";
import CuaToi from "./trang/CuaToi.jsx";

const PhienCtx = createContext(null);
export const usePhien = () => useContext(PhienCtx);

const trang = {
  "hoi-vien": ["Hội viên", UserRound, HoiVien],
  "ban-hang": ["Bán hàng", ShoppingCart, BanHang],
  cong: ["Cổng ra vào", DoorOpen, Cong],
  "lich-pt": ["Lịch PT", CalendarDays, LichPT],
  "hoa-don": ["Hóa đơn", ReceiptText, HoaDon],
  "cham-soc": ["Chăm sóc hội viên", HeartHandshake, ChamSoc],
  kho: ["Kho hàng", Package, Kho],
  "nhan-su": ["Nhân sự", Users, NhanSu],
  "chi-nhanh": ["Chi nhánh", Building2, ChiNhanh],
  "danh-muc": ["Gói và sản phẩm", Tag, DanhMuc],
  "bao-cao": ["Báo cáo", BarChart3, BaoCao],
  "tac-vu": ["Tác vụ định kỳ", Cog, TacVu],
  "hieu-nang": ["Hiệu năng", Gauge, HieuNang],
  "cua-toi": ["Gói của tôi", QrCode, CuaToi],
};
const vaiTro = {
  "le-tan": { ten: "Lễ tân", mo: "Bán gói, quét cổng, đặt lịch PT", trang: ["hoi-vien", "ban-hang", "cong", "lich-pt", "hoa-don"], cv: ["Lễ tân", "Nhân viên bán hàng"] },
  "quan-ly": { ten: "Quản lý chi nhánh", mo: "Kho, nhân viên và báo cáo của chi nhánh", trang: ["bao-cao", "kho", "cham-soc", "nhan-su", "lich-pt", "cong", "hoa-don"], cv: ["Quản lý chi nhánh"] },
  "giam-doc": { ten: "Ban giám đốc", mo: "Toàn hệ thống, danh mục, nhân sự, hiệu năng", trang: ["bao-cao", "danh-muc", "chi-nhanh", "nhan-su", "hoa-don", "tac-vu", "hieu-nang"] },
  "hoi-vien": { ten: "Hội viên", mo: "Xem gói, mã QR và tự đặt lịch PT", trang: ["cua-toi", "lich-pt"] },
};

function ChonVaiTro({ vao }) {
  const cn = useTai("chi-nhanh");
  const [vt, datVt] = useState("le-tan");
  const [maCN, datCN] = useState(1);
  const v = vaiTro[vt];
  const nv = useTai("nhan-vien", { MaCN: maCN }, !!v.cv);
  return (
    <main className="cua">
      <section className="cua-trai" aria-hidden="true">
        <svg viewBox="0 0 520 520">
          {[[250, "xanh"], [196, "vang"], [146, "do"], [100, "la"]].map(([r, m]) => <circle key={m} cx="260" cy="260" r={r} className={"to " + m} />)}
          <circle cx="260" cy="260" r="58" className="to thep" /><circle cx="260" cy="260" r="24" className="to lo" />
        </svg>
      </section>
      <section className="cua-phai">
        <h1>FitLife Hub</h1>
        <p>Bản demo đồ án, không cần mật khẩu. Mỗi tab trình duyệt giữ một vai trò riêng, nên mở hai tab để thử hai người dùng cùng lúc.</p>
        <fieldset className="chon-vt">
          <legend>Bạn vào với vai trò nào?</legend>
          {Object.entries(vaiTro).map(([k, x]) => (
            <label key={k}><input type="radio" name="vt" checked={vt === k} onChange={() => datVt(k)} /><span><b>{x.ten}</b>{x.mo}</span></label>
          ))}
        </fieldset>
        {vt === "hoi-vien" ? (
          <TimHoiVien nhan="Bạn là hội viên nào?" nut="Vào" xong={(h) => vao({ vt, MaCN: h.MaCN, MaHV: h.MaHV, ten: h.HoTen })} />
        ) : (
          <Tai t={cn}>{([ds]) => (
            <form onSubmit={(e) => {
              e.preventDefault();
              const MaNV = Number(new FormData(e.target).get("nv")) || null;
              vao({ vt, MaCN: maCN, MaNV, ten: nv.dl?.[0].find((n) => n.MaNV === MaNV)?.HoTen ?? v.ten });
            }}>
              {v.cv && <ChonO nhan="Chi nhánh" value={maCN} onChange={(e) => datCN(Number(e.target.value))} ds={ds.map((c) => [c.MaCN, c.TenCN])} />}
              {v.cv && <ChonO nhan="Nhân viên" name="nv" ds={(nv.dl?.[0] ?? []).filter((n) => v.cv.includes(n.ChucVu)).map((n) => [n.MaNV, `${n.HoTen} (${n.ChucVu})`])} />}
              <button className="nut lon" disabled={v.cv && !nv.dl}>Vào làm việc</button>
            </form>
          )}</Tai>
        )}
      </section>
    </main>
  );
}

function Khung({ phien, ra }) {
  const v = vaiTro[phien.vt];
  const cn = useTai("chi-nhanh");
  const di = useNavigate();
  const gt = useMemo(() => ({ ...phien, chiNhanh: cn.dl?.[0] ?? [], cn: cn.dl?.[0].find((c) => c.MaCN === phien.MaCN), toanHe: phien.vt === "giam-doc", taiCN: cn.taiLai }), [phien, cn.dl]);
  return (
    <PhienCtx.Provider value={gt}>
      <div className="khung">
        <nav className="thanh" aria-label="Chức năng">
          <strong className="ten-app">FitLife Hub</strong>
          <ul>{v.trang.map((k) => { const [ten, Icon] = trang[k]; return <li key={k}><NavLink to={"/" + k}><Icon size={18} aria-hidden="true" /><span>{ten}</span></NavLink></li>; })}</ul>
          <div className="ai">
            <b>{phien.ten}</b>
            <span>{v.ten}{phien.vt !== "giam-doc" && phien.vt !== "hoi-vien" && gt.cn ? `, ${gt.cn.TenCN}` : ""}</span>
            <button className="nut-chu" onClick={() => { ra(); di("/"); }}><LogOut size={15} aria-hidden="true" /> Đổi vai trò</button>
          </div>
        </nav>
        <main className="noi-dung">
          <Tai t={cn}>{() => (
            <Routes>
              {v.trang.map((k) => { const T = trang[k][2]; return <Route key={k} path={"/" + k} element={<T />} />; })}
              <Route path="*" element={<Navigate to={"/" + v.trang[0]} replace />} />
            </Routes>
          )}</Tai>
        </main>
      </div>
    </PhienCtx.Provider>
  );
}

function App() {
  // sessionStorage: mỗi tab một phiên, để demo hai người cùng đặt một PT.
  const [phien, dat] = useState(() => JSON.parse(sessionStorage.getItem("phien") ?? "null"));
  const luu = (p) => { p ? sessionStorage.setItem("phien", JSON.stringify(p)) : sessionStorage.removeItem("phien"); dat(p); };
  return <KhungBao>{phien && vaiTro[phien.vt] ? <Khung phien={phien} ra={() => luu(null)} /> : <ChonVaiTro vao={luu} />}</KhungBao>;
}
createRoot(document.getElementById("root")).render(<StrictMode><BrowserRouter><App /></BrowserRouter></StrictMode>);
