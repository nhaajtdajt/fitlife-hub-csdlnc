const nf = new Intl.NumberFormat("vi-VN");
export const so = (n) => (n == null ? "" : nf.format(n));
export const tien = (n) => (n == null ? "" : nf.format(n) + " đ");
export const gonTien = (n) =>
  Math.abs(n) >= 1e9
    ? nf.format(Math.round(n / 1e8) / 10) + " tỷ"
    : Math.abs(n) >= 1e6
      ? nf.format(Math.round(n / 1e5) / 10) + " tr"
      : nf.format(n);
