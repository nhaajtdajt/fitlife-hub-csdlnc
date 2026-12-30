export const khoaTim = (s) => {
  const t = s.replace(/\s/g, "");
  return /^\d{12}$/.test(t)
    ? { CCCD: t }
    : /^0\d{9}$/.test(t)
      ? { SDT: t }
      : /^\d{1,9}$/.test(t)
        ? { MaHV: Number(t) }
        : null;
};
export const soTrong = (f, ten) => {
  const v = String(f.get(ten) ?? "").trim();
  return v === "" ? null : Number(v);
};
