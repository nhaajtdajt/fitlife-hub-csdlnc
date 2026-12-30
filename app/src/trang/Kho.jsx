import { useState } from "react";
import { usePhien } from "../main.jsx";
import { so, tien, useTai } from "../lib.js";
import { Bang, ChonO, Hop, O, Tai, Trang, useGoi } from "../ui.jsx";

export default function Kho() {
  const { MaCN, cn } = usePhien();
  const t = useTai("danh-muc");
  const [goi, dang] = useGoi();
  const [sua, datSua] = useState(null);
  const [loc, datLoc] = useState("");
  const lam = async (MaHM, TacVu, Luong, xong) => {
    const path = `kho/${MaCN}/${MaHM}`;
    const ketQua = TacVu === "open" ? await goi("POST", "kho", { MaCN, MaHM, Luong }, xong)
      : TacVu === "close" ? await goi("DELETE", path, {}, xong)
        : await goi("PATCH", path, { Luong }, xong);
    if (ketQua) { datSua(null); t.taiLai(); }
  };
  return (
    <Trang tieuDe="Kho hàng" moTa={cn?.TenCN}>
      <Tai t={t}>{([dm, kho]) => {
        const ton = kho.filter((k) => k.MaCN === MaCN).map((k) => ({ ...k, Gia: dm.find((d) => d.MaHM === k.MaHM)?.Gia })).filter((k) => k.TenSanPham.toLowerCase().includes(loc.toLowerCase())).sort((a, b) => a.SoLuongTon - b.SoLuongTon);
        const co = new Set(kho.filter((k) => k.MaCN === MaCN).map((k) => k.MaHM));
        const chua = dm.filter((d) => d.LoaiHangMuc === "Sản phẩm" && d.DangKinhDoanh && !co.has(d.MaHM));
        return <>
          <div className="loc">
            <O nhan="Lọc sản phẩm" value={loc} onChange={(e) => datLoc(e.target.value)} />
            {chua.length > 0 && <form className="loc" onSubmit={(e) => { e.preventDefault(); const f = new FormData(e.target); lam(Number(f.get("hm")), "open", Number(f.get("sl")), "Đã mở bán tại chi nhánh."); }}>
              <ChonO nhan="Mở bán thêm" name="hm" ds={chua.map((d) => [d.MaHM, d.TenSanPham])} /><O nhan="Số lượng kiểm kê" name="sl" type="number" min={0} defaultValue={0} required /><button className="nut nhat" disabled={dang}>Mở bán</button>
            </form>}
          </div>
          <Bang dong={ton} khoa={(k) => k.MaHM} trong="Không có sản phẩm nào khớp." cot={[
            { ten: "Sản phẩm", o: (k) => k.TenSanPham }, { ten: "Giá bán", phai: true, o: (k) => tien(k.Gia) },
            { ten: "Tồn", phai: true, o: (k) => k.SoLuongTon === 0 ? <b className="het">Hết hàng</b> : so(k.SoLuongTon) },
            { ten: "", phai: true, o: (k) => <span className="hang-nut phai"><button className="nut-chu" onClick={() => datSua(k)}>Nhập hoặc điều chỉnh</button>{k.SoLuongTon === 0 && <button className="nut-chu" disabled={dang} onClick={() => lam(k.MaHM, "close", 0, "Đã ngừng bán tại chi nhánh.")}>Ngừng bán</button>}</span> }]} />
        </>;
      }}</Tai>
      {sua && <Hop tieuDe={sua.TenSanPham} dong={() => datSua(null)}>
        <form className="mau" onSubmit={(e) => { e.preventDefault(); const n = Number(new FormData(e.target).get("sl")); lam(sua.MaHM, "adjust", n, `Tồn mới là ${so(sua.SoLuongTon + n)}.`); }}>
          <p>Đang tồn {so(sua.SoLuongTon)}.</p>
          <O nhan="Số lượng thay đổi" name="sl" type="number" step={1} required autoFocus goiY="Số dương để nhập thêm, số âm để giảm khi kiểm kê thiếu." />
          <button className="nut" disabled={dang}>Lưu số tồn</button>
        </form></Hop>}
    </Trang>
  );
}
