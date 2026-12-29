import { useState } from "react";
import { usePhien } from "../main.jsx";
import { homNay, ngayGio, so, soTrong, tien, useTai } from "../lib.js";
import { Bang, ChonO, Hop, O, Tai, Trang } from "../ui.jsx";

function ChiTiet({ MaHD, dong }) {
  const t = useTai("hoa-don", { MaHD });
  return (
    <Hop tieuDe={`Hóa đơn ${MaHD}`} dong={dong}>
      <Tai t={t}>{([[h], ds]) => <>
        <p>{ngayGio(h.NgayLap)}, hội viên {h.MaHV}, nhân viên {h.MaNV}, {h.HinhThucThanhToan.toLowerCase()}</p>
        <Bang dong={ds} khoa={(d) => d.MaHM} cot={[
          { ten: "Hàng mục", o: (d) => d.TenSanPham }, { ten: "SL", phai: true, o: (d) => so(d.SoLuong) }, { ten: "Đơn giá", phai: true, o: (d) => tien(d.DonGia) }, { ten: "Thành tiền", phai: true, o: (d) => tien(d.ThanhTien) }]} />
        <p className="tong"><span>Giảm giá {tien(h.GiamGia)}. Thực thu</span><b>{tien(h.TongTien)}</b></p>
      </>}</Tai>
    </Hop>
  );
}
export default function HoaDon() {
  const { MaCN, toanHe, chiNhanh } = usePhien();
  const [loc, dat] = useState({ MaCN: toanHe ? null : MaCN, Tu: homNay(-1), Den: homNay() });
  const [xem, datXem] = useState(null);
  const t = useTai("hoa-don", loc);
  const ten = (m) => chiNhanh.find((c) => c.MaCN === m)?.TenCN ?? m;
  return (
    <Trang tieuDe="Hóa đơn" moTa="Hóa đơn đã thanh toán chỉ xem, không sửa hay xóa được.">
      <form className="loc" onSubmit={(e) => { e.preventDefault(); const f = new FormData(e.target); const MaHD = soTrong(f, "MaHD");
        dat(MaHD ? { MaHD } : { MaHV: soTrong(f, "MaHV"), MaCN: soTrong(f, "MaCN"), Tu: f.get("Tu") || null, Den: f.get("Den") || null }); }}>
        <O nhan="Mã hóa đơn" name="MaHD" type="number" min={1} />
        <O nhan="Mã hội viên" name="MaHV" type="number" min={1} />
        <ChonO nhan="Chi nhánh" name="MaCN" defaultValue={loc.MaCN ?? ""} ds={[["", "Tất cả"], ...chiNhanh.map((c) => [c.MaCN, c.TenCN])]} />
        <O nhan="Từ ngày" name="Tu" type="date" defaultValue={loc.Tu} /><O nhan="Đến ngày" name="Den" type="date" defaultValue={loc.Den} />
        <button className="nut">Lọc hóa đơn</button>
      </form>
      <Tai t={t}>{([ds]) => <>
        <Bang dong={ds} khoa={(h) => h.MaHD} chon={(h) => datXem(h.MaHD)} trong="Không có hóa đơn nào khớp bộ lọc." cot={[
          { ten: "Hóa đơn", o: (h) => h.MaHD }, { ten: "Lúc", o: (h) => ngayGio(h.NgayLap) }, { ten: "Hội viên", o: (h) => h.MaHV }, { ten: "Chi nhánh", o: (h) => ten(h.MaCN) },
          { ten: "Hình thức", o: (h) => h.HinhThucThanhToan }, { ten: "Giảm giá", phai: true, o: (h) => tien(h.GiamGia) }, { ten: "Thực thu", phai: true, o: (h) => tien(h.TongTien) }]} />
        {ds.length === 100 && <p className="trong">Chỉ hiện 100 hóa đơn mới nhất.</p>}
      </>}</Tai>
      {xem && <ChiTiet MaHD={xem} dong={() => datXem(null)} />}
    </Trang>
  );
}
