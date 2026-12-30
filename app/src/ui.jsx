import { createContext, useCallback, useContext, useEffect, useId, useRef, useState } from "react";
import QRCode from "qrcode";
import { X } from "lucide-react";
import { api, khoaTim, so, tien } from "./lib.js";

/* Báo kết quả ở góc màn hình */
const BaoCtx = createContext(() => {});
export const useBao = () => useContext(BaoCtx);
export function KhungBao({ children }) {
  const [ds, dat] = useState([]);
  const bao = useCallback((chu, loi = false) => {
    const id = Math.random();
    dat((d) => [...d.slice(-2), { id, chu, loi }]);
    setTimeout(() => dat((d) => d.filter((x) => x.id !== id)), loi ? 9000 : 5000);
  }, []);
  return (
    <BaoCtx.Provider value={bao}>
      {children}
      <div className="bao" aria-live="polite">
        {ds.map((x) => (
          <div key={x.id} className={x.loi ? "bao-o loi" : "bao-o"}>
            <span>{x.chu}</span>
            <button className="tron" aria-label="Đóng thông báo" onClick={() => dat((d) => d.filter((y) => y.id !== x.id))}><X size={16} /></button>
          </div>
        ))}
      </div>
    </BaoCtx.Provider>
  );
}

/* Gọi API từ nút bấm: khóa nút khi đang chạy, báo lỗi, trả null nếu lỗi */
export function useGoi() {
  const bao = useBao();
  const [dang, datDang] = useState(false);
  const goi = useCallback(async (method, duong, body, xong) => {
    datDang(true);
    try {
      const kq = await api(method, duong, body);
      if (xong) bao(typeof xong === "function" ? xong(kq) : xong);
      return kq;
    } catch (e) {
      bao(e.message, true);
      return null;
    } finally {
      datDang(false);
    }
  }, [bao]);
  return [goi, dang];
}

/* Loại gói mang màu bánh tạ; luôn đi kèm chữ */
const mau = { Gym: "xanh", Yoga: "la", PT: "do", Spa: "vang", "Vé lượt": "xam", "Sản phẩm": "trang" };
export const Loai = ({ loai }) => (
  <span className="loai"><i className={"dia " + mau[loai]} aria-hidden="true" />{loai}</span>
);

/* Thanh đòn: mỗi bánh 5 triệu, khóa tạ ở mốc 20 và 50 triệu */
export function ThanhDon({ chiTieu, hang }) {
  const banh = Array.from({ length: 10 }, (_, i) => Math.max(0, Math.min(1, (chiTieu - i * 5e6) / 5e6)));
  const x = (i) => 40 + i * 34 + (i >= 4 ? 16 : 0);
  const con = chiTieu < 2e7 ? ["Gold", 2e7 - chiTieu] : chiTieu < 5e7 ? ["Platinum", 5e7 - chiTieu] : null;
  return (
    <figure className="don">
      <svg viewBox="0 0 430 118" role="img" aria-label={`Chi tiêu trong năm ${tien(chiTieu)}, hạng ${hang}`}>
        <rect x="0" y="50" width="424" height="8" rx="2" className="don-thanh" />
        <rect x="22" y="38" width="10" height="32" rx="2" className="don-co" />
        {banh.map((t, i) => {
          const h = 46 + i * 5;
          return (
            <g key={i}>
              {t < 1 && <rect x={x(i)} y={54 - h / 2} width="28" height={h} rx="4" className="banh-trong" />}
              {t > 0 && <rect x={x(i)} y={54 - h / 2} width={Math.max(3, 28 * t)} height={h} rx={t < 0.3 ? 1 : 4} className={i < 4 ? "banh moc1" : "banh moc2"} />}
            </g>
          );
        })}
        {[[176, 2e7, "Gold 20 tr"], [396, 5e7, "Platinum 50 tr"]].map(([cx, m, ten]) => (
          <g key={ten} className={chiTieu >= m ? "khoa dat" : "khoa"}>
            <rect x={cx} y="40" width="10" height="28" rx="2" />
            <text x={cx + 5} y="114" textAnchor={m === 5e7 ? "end" : "middle"} dx={m === 5e7 ? 26 : 0}>{ten}</text>
          </g>
        ))}
      </svg>
      <figcaption>{con ? <>Còn <b>{tien(con[1])}</b> nữa để lên {con[0]}</> : "Đã ở hạng cao nhất của năm"}</figcaption>
    </figure>
  );
}
export const Hang = ({ hang }) => <span className={"hang " + hang?.toLowerCase()}>{hang}</span>;

export function Bang({ cot, dong, khoa, chon, dangChon, trong = "Không có dữ liệu." , toiDa = 200 }) {
  if (!dong?.length) return <p className="trong">{trong}</p>;
  return (
    <div className="cuon">
      <table>
        <thead><tr>{cot.map((c) => <th key={c.ten} className={c.phai ? "phai" : undefined} scope="col">{c.ten}</th>)}</tr></thead>
        <tbody>
          {dong.slice(0, toiDa).map((d, i) => (
            <tr key={khoa ? khoa(d) : i} className={dangChon != null && khoa(d) === dangChon ? "dang-chon" : undefined}>
              {cot.map((c, j) => (
                <td key={c.ten} className={c.phai ? "phai" : undefined}>
                  {chon && j === 0 ? <button className="nut-chu" onClick={() => chon(d)}>{c.o(d)}</button> : c.o(d)}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
      {dong.length > toiDa && <p className="trong">Đang hiện {so(toiDa)} trong {so(dong.length)} dòng. Lọc thêm để thu gọn.</p>}
    </div>
  );
}

export function O({ nhan, goiY, children, ...p }) {
  const id = useId();
  return (
    <div className="o">
      <label htmlFor={id}>{nhan}</label>
      {children ? children(id) : <input id={id} aria-describedby={goiY ? id + "g" : undefined} {...p} />}
      {goiY && <small id={id + "g"}>{goiY}</small>}
    </div>
  );
}
export const ChonO = ({ nhan, ds, ...p }) => (
  <O nhan={nhan}>{(id) => <select id={id} {...p}>{ds.map(([v, t]) => <option key={v} value={v}>{t}</option>)}</select>}</O>
);

export function Hop({ tieuDe, dong, children }) {
  const r = useRef();
  useEffect(() => { r.current.showModal(); }, []);
  return (
    <dialog ref={r} onClose={dong} onClick={(e) => e.target === r.current && r.current.close()}>
      <div className="hop">
        <header><h2>{tieuDe}</h2><button className="tron" aria-label="Đóng" onClick={() => r.current.close()}><X size={20} /></button></header>
        {children}
      </div>
    </dialog>
  );
}

export function MaQR({ ma }) {
  const r = useRef();
  useEffect(() => { QRCode.toCanvas(r.current, String(ma), { width: 220, margin: 1 }); }, [ma]);
  return <canvas ref={r} role="img" aria-label={`Mã QR của gói ${ma}`} />;
}

export function Trang({ tieuDe, moTa, phai, children }) {
  return (
    <>
      <header className="dau-trang"><div><h1>{tieuDe}</h1>{moTa && <p>{moTa}</p>}</div>{phai && <div className="dau-phai">{phai}</div>}</header>
      {children}
    </>
  );
}
export function Tai({ t, children }) {
  if (t.loi) return <p className="loi-tai" role="alert">{t.loi} <button className="nut nhat" onClick={t.taiLai}>Tải lại</button></p>;
  if (!t.dl) return <p className="trong">{t.dang ? "Đang tải…" : ""}</p>;
  return <div className={t.dang ? "kq dang-tai" : "kq"}>{children(t.dl)}</div>;
}
export const Tab = ({ ds, chon, dat }) => (
  <div className="tab" role="tablist">{ds.map(([k, t]) => <button key={k} role="tab" aria-selected={chon === k} onClick={() => dat(k)}>{t}</button>)}</div>
);

/* Ô tìm hội viên dùng ở quầy, lịch PT */
export function TimHoiVien({ nhan = "Tìm hội viên", xong, nut = "Tìm", tuDong }) {
  const [goi, dang] = useGoi();
  const bao = useBao();
  const tim = async (chu) => {
    const k = khoaTim(chu);
    if (!k) return bao("Nhập số điện thoại (10 số), CCCD (12 số) hoặc mã hội viên.", true);
    const kq = k.MaHV ? await goi("GET", "hoi-vien", k) : await goi("POST", "hoi-vien/tra-cuu", k);
    if (!kq) return;
    if (!kq[0].length) return bao("Không tìm thấy hội viên nào khớp.", true);
    xong({ ...kq[0][0], goi: kq[1] });
  };
  useEffect(() => { if (tuDong) tim(String(tuDong)); }, [tuDong]);
  return (
    <form className="tim" onSubmit={(e) => { e.preventDefault(); tim(new FormData(e.target).get("tim")); }}>
      <O nhan={nhan} name="tim" placeholder="SĐT, CCCD hoặc mã hội viên" autoComplete="off" required />
      <button className="nut" disabled={dang}>{nut}</button>
    </form>
  );
}

/* Cột ngang: một màu, số ghi ở cuối thanh, có giá trị đầy đủ khi rê chuột */
export function CotNgang({ ds, dinhDang = so }) {
  const max = Math.max(1, ...ds.map((d) => d.gt));
  return (
    <ul className="cot-ngang">
      {ds.map((d) => (
        <li key={d.ten} title={`${d.ten}: ${dinhDang(d.gt)}`}>
          <span className="cn-ten">{d.ten}</span>
          <span className="cn-ranh"><i style={{ width: `${(d.gt / max) * 100}%` }} /></span>
          <span className="cn-so">{d.nhan ?? dinhDang(d.gt)}</span>
        </li>
      ))}
    </ul>
  );
}
