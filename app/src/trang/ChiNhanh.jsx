import { useState } from "react";
import { usePhien } from "../main.jsx";
import { ngay, so, tien, useTai } from "../lib.js";
import { Bang, Hop, O, Tai, Trang, useGoi } from "../ui.jsx";

function Muc({ MaCN, xong }) {
  const t = useTai("hoa-hong/muc", { MaCN });
  const [goi, dang] = useGoi();
  return <section><h3>Hoa hồng PT mỗi buổi</h3>
    <Tai t={t}>{([ds]) => <Bang dong={ds} khoa={(d) => d.NgayBatDau} trong="Chưa có mức nào." cot={[{ ten: "Từ ngày", o: (d) => ngay(d.NgayBatDau) }, { ten: "Đến ngày", o: (d) => ngay(d.NgayKetThuc) || "Chưa kết thúc" }, { ten: "Mỗi buổi", phai: true, o: (d) => tien(d.MucHoaHongMoiBuoi) }]} />}</Tai>
    <form className="loc" onSubmit={async (e) => { e.preventDefault(); if (await goi("POST", "hoa-hong/doi-muc", { MaCN, Muc: Number(new FormData(e.target).get("muc")) }, (k) => `Mức mới có hiệu lực từ ${ngay(k[0][0].NgayHieuLuc)}.`)) { t.taiLai(); xong(); } }}>
      <O nhan="Mức mới (đồng)" name="muc" type="number" min={0} step={1000} required /><button className="nut nhat" disabled={dang}>Áp dụng từ ngày mai</button></form></section>;
}
export default function ChiNhanh() {
  const { chiNhanh, taiCN } = usePhien();
  const [sua, dat] = useState(null);
  const [goi, dang] = useGoi();
  return (
    <Trang tieuDe="Chi nhánh" phai={<button className="nut" onClick={() => dat({})}>Thêm chi nhánh</button>}>
      <Bang dong={chiNhanh} khoa={(c) => c.MaCN} chon={dat} cot={[
        { ten: "Chi nhánh", o: (c) => c.TenCN }, { ten: "Địa chỉ", o: (c) => c.DiaChi }, { ten: "Điện thoại", o: (c) => c.SDT }, { ten: "Mở cửa", o: (c) => `${c.GioMoCua} đến ${c.GioDongCua}` },
        { ten: "Sức chứa", phai: true, o: (c) => so(c.SucChua) }, { ten: "Hoa hồng mỗi buổi", phai: true, o: (c) => tien(c.MucHoaHongMoiBuoi) || "Chưa đặt" }]} />
      {sua && <Hop tieuDe={sua.TenCN ?? "Chi nhánh mới"} dong={() => dat(null)}>
        <form className="mau" onSubmit={async (e) => { e.preventDefault(); const f = new FormData(e.target);
          if (await goi(sua.MaCN ? "PUT" : "POST", sua.MaCN ? `chi-nhanh/${sua.MaCN}` : "chi-nhanh", { TenCN: f.get("Ten").trim(), DiaChi: f.get("DiaChi").trim(), SDT: f.get("SDT"), GioMoCua: f.get("Mo"), GioDongCua: f.get("Dong"), SucChua: Number(f.get("SucChua")) }, "Đã lưu chi nhánh.")) { dat(null); taiCN(); } }}>
          <O nhan="Tên" name="Ten" defaultValue={sua.TenCN} required maxLength={100} /><O nhan="Địa chỉ" name="DiaChi" defaultValue={sua.DiaChi} required maxLength={255} />
          <O nhan="Điện thoại" name="SDT" defaultValue={sua.SDT} required pattern="[0-9]{10}" title="10 chữ số" /><O nhan="Sức chứa" name="SucChua" type="number" min={1} defaultValue={sua.SucChua} required />
          <O nhan="Giờ mở cửa" name="Mo" type="time" defaultValue={sua.GioMoCua ?? "06:00"} required /><O nhan="Giờ đóng cửa" name="Dong" type="time" defaultValue={sua.GioDongCua ?? "22:00"} required />
          <button className="nut" disabled={dang}>Lưu chi nhánh</button>
        </form>
        {sua.MaCN && <Muc MaCN={sua.MaCN} xong={taiCN} />}
      </Hop>}
    </Trang>
  );
}
