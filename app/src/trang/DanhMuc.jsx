import { useState } from "react";
import { soTrong, tien, useTai } from "../lib.js";
import { Bang, ChonO, Hop, Loai, O, Tab, Tai, Trang, useGoi } from "../ui.jsx";

export default function DanhMuc() {
  const [tab, datTab] = useState("goi");
  const g = useTai("goi", { ChiDangBan: false });
  const s = useTai("danh-muc", {}, tab === "sp");
  const [hop, datHop] = useState(null);
  const [loai, datLoai] = useState("Gym");
  const [goi, dang] = useGoi();
  const laSP = tab === "sp";
  const gui = async (e) => {
    e.preventDefault();
    const f = new FormData(e.target), Ten = f.get("Ten").trim(), Gia = Number(f.get("Gia")), ban = f.get("ban") !== "0";
    const kq = laSP ? await goi(hop.MaHM ? "PUT" : "POST", hop.MaHM ? `san-pham/${hop.MaHM}` : "san-pham", { Ten, Gia, Ban: ban }, "Đã lưu sản phẩm.")
      : hop.MaHM ? await goi("PATCH", "goi/sua", { MaHM: hop.MaHM, Ten, Gia, DangKinhDoanh: ban }, "Đã lưu gói.")
      : await goi("POST", "goi/them", { Ten, Loai: loai, Gia, ThoiHanThang: soTrong(f, "thang"), SoBuoiBanDau: ["Spa", "Vé lượt"].includes(loai) ? 1 : soTrong(f, "buoi") }, "Đã thêm gói.");
    if (kq) { datHop(null); (laSP ? s : g).taiLai(); }
  };
  const cot = [
    { ten: "Tên", o: (d) => d.TenSanPham }, { ten: "Loại", o: (d) => <Loai loai={d.LoaiHangMuc} /> },
    ...(laSP ? [] : [{ ten: "Thời hạn", phai: true, o: (d) => (d.ThoiHanThang ? `${d.ThoiHanThang} tháng` : "7 ngày") }, { ten: "Số buổi", phai: true, o: (d) => d.SoBuoiBanDau ?? "Không giới hạn" }]),
    { ten: "Giá", phai: true, o: (d) => tien(d.Gia) }, { ten: "Trạng thái", o: (d) => (d.DangKinhDoanh ? "Đang bán" : <span className="mo">Ngừng bán</span>) },
  ];
  return (
    <Trang tieuDe="Gói và sản phẩm" moTa="Giá mới chỉ áp dụng cho hóa đơn sau này. Gói đã bán giữ nguyên quyền lợi." phai={<button className="nut" onClick={() => datHop({})}>{laSP ? "Thêm sản phẩm" : "Thêm gói"}</button>}>
      <Tab chon={tab} dat={datTab} ds={[["goi", "Gói dịch vụ"], ["sp", "Sản phẩm"]]} />
      <Tai t={laSP ? s : g}>{(dl) => <Bang dong={laSP ? dl[0].filter((d) => d.LoaiHangMuc === "Sản phẩm") : dl[0]} khoa={(d) => d.MaHM} chon={datHop} cot={cot} />}</Tai>
      {hop && <Hop tieuDe={hop.TenSanPham ?? (laSP ? "Sản phẩm mới" : "Gói mới")} dong={() => datHop(null)}>
        <form className="mau" onSubmit={gui}>
          <O nhan="Tên" name="Ten" defaultValue={hop.TenSanPham} required maxLength={150} />
          <O nhan="Giá (đồng)" name="Gia" type="number" min={1} step={1} defaultValue={hop.Gia} required />
          {!laSP && !hop.MaHM && <>
            <ChonO nhan="Loại" value={loai} onChange={(e) => datLoai(e.target.value)} ds={["Gym", "Yoga", "PT", "Spa", "Vé lượt"].map((x) => [x, x])} />
            {["Gym", "Yoga", "PT"].includes(loai) && <ChonO nhan="Thời hạn" name="thang" ds={(loai === "PT" ? [3, 6, 12] : [1, 3, 6, 12]).map((n) => [n, `${n} tháng`])} />}
            {loai === "PT" && <O nhan="Số buổi" name="buoi" type="number" min={1} required />}
          </>}
          {hop.MaHM && !laSP && <p>Muốn đổi thời hạn hoặc số buổi thì ngừng gói này và thêm gói mới.</p>}
          {(hop.MaHM || laSP) && <ChonO nhan="Trạng thái" name="ban" defaultValue={hop.DangKinhDoanh === false ? "0" : "1"} ds={[["1", "Đang bán"], ["0", "Ngừng bán"]]} />}
          <button className="nut" disabled={dang}>{hop.MaHM ? "Lưu" : "Thêm"}</button>
        </form></Hop>}
    </Trang>
  );
}
