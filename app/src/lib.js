import { useCallback, useEffect, useState } from "react";

export async function api(duong, body = {}) {
  let res;
  try {
    res = await fetch("/api/" + duong, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) });
  } catch {
    throw new Error("Không gọi được máy chủ. Kiểm tra cửa sổ đang chạy npm start.");
  }
  const kq = await res.json();
  if (!res.ok) throw Object.assign(new Error(kq.loi), { ma: kq.ma });
  return kq;
}

// Tải dữ liệu khi khóa đổi; bỏ kết quả của lần gọi cũ về muộn.
export function useTai(duong, body, bat = true) {
  const khoa = JSON.stringify(body ?? {});
  const [s, dat] = useState({ dl: null, loi: null, dang: bat });
  const [lan, tang] = useState(0);
  useEffect(() => {
    if (!bat) return dat({ dl: null, loi: null, dang: false });
    let con = true;
    dat((c) => ({ ...c, dang: true, loi: null }));
    api(duong, JSON.parse(khoa)).then((dl) => con && dat({ dl, loi: null, dang: false }), (e) => con && dat({ dl: null, loi: e.message, dang: false }));
    return () => { con = false; };
  }, [duong, khoa, bat, lan]);
  return { ...s, taiLai: useCallback(() => tang((n) => n + 1), []) };
}

const nf = new Intl.NumberFormat("vi-VN");
export const so = (n) => (n == null ? "" : nf.format(n));
export const tien = (n) => (n == null ? "" : nf.format(n) + " đ");
export const gonTien = (n) =>
  Math.abs(n) >= 1e9 ? nf.format(Math.round(n / 1e8) / 10) + " tỷ" : Math.abs(n) >= 1e6 ? nf.format(Math.round(n / 1e5) / 10) + " tr" : nf.format(n);
export const ngay = (s) => (s ? s.slice(0, 10).split("-").reverse().join("/") : "");
export const ngayGio = (s) => (s ? `${s.slice(11, 16)} ${ngay(s)}` : "");
export const thuTrongTuan = (s) => ["Chủ nhật", "Thứ hai", "Thứ ba", "Thứ tư", "Thứ năm", "Thứ sáu", "Thứ bảy"][new Date(s + "T00:00:00Z").getUTCDay()];
// Ngày theo giờ Việt Nam, dù máy đặt múi giờ nào.
export const homNay = (them = 0) => new Date(Date.now() + (7 * 60 + them * 1440) * 60000).toISOString().slice(0, 10);
export const congNgay = (s, n) => new Date(Date.parse(s + "T00:00:00Z") + n * 864e5).toISOString().slice(0, 10);
export const thangTruoc = () => {
  const [y, m] = homNay().split("-").map(Number);
  return m === 1 ? { Nam: y - 1, Thang: 12 } : { Nam: y, Thang: m - 1 };
};
export const khoaTim = (s) => {
  const t = s.replace(/\s/g, "");
  return /^\d{12}$/.test(t) ? { CCCD: t } : /^0\d{9}$/.test(t) ? { SDT: t } : /^\d{1,9}$/.test(t) ? { MaHV: Number(t) } : null;
};
export const soTrong = (f, ten) => { const v = String(f.get(ten) ?? "").trim(); return v === "" ? null : Number(v); };
