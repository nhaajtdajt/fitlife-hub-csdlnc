import { useMemo, useState } from "react";
import { usePhien } from "../main.jsx";
import { api, congNgay, homNay, ngay, thuTrongTuan, useTai } from "../lib.js";
import { Bang, ChonO, Hop, O, Tai, TimHoiVien, Trang, useBao, useGoi } from "../ui.jsx";

const tt = ["Đã đặt", "Đã hủy", "Hoàn thành"];

export function LichCuaHoiVien({ MaHV, lan = 0, doi }) {
  const [goi, dang] = useGoi();
  const { chiNhanh } = usePhien();
  const t = useTai("lich-su-tap", { MaHV, Tu: homNay(-60), Den: homNay(90) });
  const [cham, datCham] = useState(null);
  const [cu, datCu] = useState(lan);
  if (cu !== lan) { datCu(lan); t.taiLai(); }
  const xong = () => { t.taiLai(); doi?.(); };
  return (
    <Tai t={t}>{([vao, lich]) => <>
      <h3>Lịch PT</h3>
      <Bang dong={[...lich].reverse()} khoa={(l) => l.MaLH} trong="Chưa đặt buổi PT nào." cot={[
        { ten: "Ngày", o: (l) => `${l.ThoiGianBatDau} ${ngay(l.NgayTap)}` }, { ten: "PT", o: (l) => l.MaNV }, { ten: "Chi nhánh", o: (l) => chiNhanh.find((c) => c.MaCN === l.MaCN)?.TenCN },
        { ten: "Trạng thái", o: (l) => <span className={"tt" + l.TrangThai}>{tt[l.TrangThai]}</span> },
        { ten: "", phai: true, o: (l) => l.TrangThai === 0
          ? <button className="nut-chu" disabled={dang} onClick={async () => { if (await goi("PATCH", "lich-pt/huy", { MaHV, MaLH: l.MaLH }, "Đã hủy lịch, buổi tập được trả lại gói.")) xong(); }}>Hủy lịch</button>
          : l.TrangThai === 2 ? <button className="nut-chu" onClick={() => datCham(l)}>Đánh giá</button> : null }]} />
      <h3>Lượt vào phòng tập</h3>
      <Bang dong={vao} toiDa={20} khoa={(v) => v.MaCI} trong="Chưa có lượt vào nào trong 60 ngày qua." cot={[
        { ten: "Vào", o: (v) => `${v.ThoiGianVao.slice(11, 16)} ${ngay(v.ThoiGianVao)}` }, { ten: "Ra", o: (v) => (v.ThoiGianRa ? v.ThoiGianRa.slice(11, 16) : "Đang ở trong") }, { ten: "Chi nhánh", o: (v) => chiNhanh.find((c) => c.MaCN === v.MaCN)?.TenCN }]} />
      {cham && <Hop tieuDe={`Đánh giá buổi ${ngay(cham.NgayTap)}`} dong={() => datCham(null)}>
        <form className="mau" onSubmit={async (e) => { e.preventDefault(); const f = new FormData(e.target);
          if (await goi("POST", "lich-pt/danh-gia", { MaHV, MaLH: cham.MaLH, Diem: Number(f.get("Diem")), NhanXet: f.get("NhanXet").trim() || null }, "Đã gửi đánh giá.")) datCham(null); }}>
          <ChonO nhan="Điểm" name="Diem" defaultValue="5" ds={[5, 4, 3, 2, 1].map((n) => [n, `${n} trên 5`])} />
          <O nhan="Nhận xét" name="NhanXet" maxLength={1000} goiY="Có thể để trống." />
          <button className="nut" disabled={dang}>Gửi đánh giá</button>
        </form></Hop>}
    </>}</Tai>
  );
}

export default function LichPT() {
  const p = usePhien();
  const tuDat = p.vt === "hoi-vien";
  const [MaCN, datCN] = useState(p.MaCN);
  const [Ngay, datNgay] = useState(homNay(1));
  const [loc, datLoc] = useState("");
  const [o, datO] = useState(null);
  const [hv, datHV] = useState(tuDat ? { MaHV: p.MaHV, HoTen: p.ten } : null);
  const [doiThu, datDoiThu] = useState(null);
  const [lan, tang] = useState(0);
  const [goi, dang] = useGoi();
  const bao = useBao();
  const trong = useTai("lich-pt/trong", { MaCN, Ngay });
  const nv = useTai("nhan-vien", { ChucVu: "PT" });
  const cn = p.chiNhanh.find((c) => c.MaCN === MaCN);
  const gio = cn ? Array.from({ length: Number(cn.GioDongCua.slice(0, 2)) - Number(cn.GioMoCua.slice(0, 2)) }, (_, i) => `${String(Number(cn.GioMoCua.slice(0, 2)) + i).padStart(2, "0")}:00`) : [];
  const bang = useMemo(() => {
    const m = new Map();
    for (const k of trong.dl?.[0] ?? []) (m.get(k.MaNV) ?? m.set(k.MaNV, new Set()).get(k.MaNV)).add(k.Gio);
    // PT kín lịch cả ngày không có dòng trống nào nên lấy thêm từ danh sách nhân viên của chi nhánh.
    for (const n of nv.dl?.[0] ?? []) if (n.MaCNHienTai === MaCN && !m.has(n.MaNV)) m.set(n.MaNV, new Set());
    const ten = new Map((nv.dl?.[0] ?? []).map((n) => [n.MaNV, n.HoTen]));
    return [...m].map(([id, g]) => ({ id, ten: ten.get(id) ?? `PT ${id}`, g })).filter((x) => (x.ten + x.id).toLowerCase().includes(loc.toLowerCase())).sort((a, b) => a.id - b.id);
  }, [trong.dl, nv.dl, MaCN, loc]);
  const moi = () => { trong.taiLai(); tang((n) => n + 1); };
  const dat = async () => {
    if (await goi("POST", "lich-pt/dat", { MaHV: hv.MaHV, MaNV: o.MaNV, MaCN, Ngay, Gio: o.Gio }, `Đã đặt ${o.ten} lúc ${o.Gio} ngày ${ngay(Ngay)}.`)) datO(null);
    moi();
  };
  const tranh = async () => {
    const kq = await Promise.allSettled([hv, doiThu].map((h) => api("POST", "lich-pt/dat", { MaHV: h.MaHV, MaNV: o.MaNV, MaCN, Ngay, Gio: o.Gio })));
    [hv, doiThu].forEach((h, i) => bao(kq[i].status === "fulfilled" ? `${h.HoTen}: đặt được.` : `${h.HoTen}: ${kq[i].reason.message}`, kq[i].status !== "fulfilled"));
    datO(null); moi();
  };
  return (
    <Trang tieuDe="Lịch PT" moTa={`${thuTrongTuan(Ngay)}, ${ngay(Ngay)}`}>
      <div className="loc">
        <ChonO nhan="Chi nhánh" value={MaCN} onChange={(e) => { datCN(Number(e.target.value)); datO(null); }} ds={p.chiNhanh.map((c) => [c.MaCN, c.TenCN])} />
        <O nhan="Ngày tập" type="date" value={Ngay} min={homNay()} onChange={(e) => { if (e.target.value) { datNgay(e.target.value); datO(null); } }} />
        <button className="nut nhat" onClick={() => { datNgay(congNgay(Ngay, 1)); datO(null); }}>Ngày tiếp theo</button>
        <O nhan="Lọc PT" value={loc} onChange={(e) => datLoc(e.target.value)} placeholder="Tên hoặc mã" />
      </div>
      <div className="lich-khung">
        <div className="cuon lich-cuon">
          <Tai t={trong}>{() => (
            <table className="lich">
              <thead><tr><th scope="col">PT</th>{gio.map((g) => <th key={g} scope="col">{g.slice(0, 2)}h</th>)}</tr></thead>
              <tbody>{bang.map((x) => (
                <tr key={x.id}><th scope="row">{x.ten}<small>{x.id}</small></th>
                  {gio.map((g) => { const r = x.g.has(g); const c = o?.MaNV === x.id && o.Gio === g; return (
                    <td key={g}>{r ? <button className={c ? "khung-gio chon" : "khung-gio"} aria-pressed={c} aria-label={`${x.ten} lúc ${g}, còn trống`} onClick={() => datO({ MaNV: x.id, Gio: g, ten: x.ten })} /> : <span className="kin" role="img" aria-label="Đã kín hoặc đã qua" />}</td>); })}
                </tr>))}</tbody>
            </table>
          )}</Tai>
          {!trong.dang && !bang.length && <p className="trong">Không có PT nào khớp.</p>}
        </div>
        <aside className="phieu">
          <p className="chu-giai"><span><i className="khung-gio" />Còn trống</span><span><i className="kin" />Đã kín</span></p>
          {o ? <p className="da-chon">{o.ten}<b>{o.Gio}, {ngay(Ngay)}</b></p> : <p className="trong">Chọn một ô trống trong lịch.</p>}
          {!tuDat && (hv ? <div className="phieu-hv"><div><b>{hv.HoTen}</b><span>Mã {hv.MaHV}</span></div><button className="nut-chu" onClick={() => datHV(null)}>Đổi</button></div> : <TimHoiVien nhan="Đặt cho hội viên" nut="Chọn" xong={datHV} />)}
          <button className="nut lon" disabled={!o || !hv || dang} onClick={dat}>Đặt buổi tập</button>
          {!tuDat && <details>
            <summary>Thử hai người đặt cùng lúc</summary>
            <p>Gửi hai yêu cầu cùng một PT, cùng giờ trong cùng một lúc. Chỉ một người đặt được.</p>
            {doiThu ? <div className="phieu-hv"><div><b>{doiThu.HoTen}</b><span>Mã {doiThu.MaHV}</span></div><button className="nut-chu" onClick={() => datDoiThu(null)}>Đổi</button></div> : <TimHoiVien nhan="Người thứ hai" nut="Chọn" xong={datDoiThu} />}
            <button className="nut nhat" disabled={!o || !hv || !doiThu} onClick={tranh}>Gửi hai yêu cầu</button>
          </details>}
        </aside>
      </div>
      {hv && <section><h2>{tuDat ? "Lịch của bạn" : `Lịch của ${hv.HoTen}`}</h2><LichCuaHoiVien MaHV={hv.MaHV} lan={lan} doi={trong.taiLai} /></section>}
    </Trang>
  );
}
