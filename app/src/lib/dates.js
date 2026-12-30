export const ngay = (s) => (s ? s.slice(0, 10).split("-").reverse().join("/") : "");
export const ngayGio = (s) => (s ? `${s.slice(11, 16)} ${ngay(s)}` : "");
export const thuTrongTuan = (s) =>
  ["Chủ nhật", "Thứ hai", "Thứ ba", "Thứ tư", "Thứ năm", "Thứ sáu", "Thứ bảy"][
    new Date(s + "T00:00:00Z").getUTCDay()
  ];
// Ngày theo giờ Việt Nam, dù máy đặt múi giờ nào.
export const homNay = (them = 0) =>
  new Date(Date.now() + (7 * 60 + them * 1440) * 60000).toISOString().slice(0, 10);
export const congNgay = (s, n) => new Date(Date.parse(s + "T00:00:00Z") + n * 864e5).toISOString().slice(0, 10);
export const thangTruoc = () => {
  const [y, m] = homNay().split("-").map(Number);
  return m === 1 ? { Nam: y - 1, Thang: 12 } : { Nam: y, Thang: m - 1 };
};
