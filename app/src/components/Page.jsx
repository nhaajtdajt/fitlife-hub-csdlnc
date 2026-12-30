export function Page({ tieuDe, moTa, phai, children }) {
  return (
    <>
      <header className="dau-trang">
        <div>
          <h1>{tieuDe}</h1>
          {moTa && <p>{moTa}</p>}
        </div>
        {phai && <div className="dau-phai">{phai}</div>}
      </header>
      {children}
    </>
  );
}
export function QueryState({ t, children }) {
  if (t.loi)
    return (
      <p className="loi-tai" role="alert">
        {t.loi}{" "}
        <button type="button" className="nut nhat" onClick={t.taiLai}>
          Tải lại
        </button>
      </p>
    );
  if (!t.dl) return <p className="trong">{t.dang ? "Đang tải…" : ""}</p>;
  return <div className={t.dang ? "kq dang-tai" : "kq"}>{children(t.dl)}</div>;
}
export const Tabs = ({ ds, chon, dat }) => (
  <div className="tab" role="tablist">
    {ds.map(([k, t]) => (
      <button key={k} role="tab" aria-selected={chon === k} onClick={() => dat(k)}>
        {t}
      </button>
    ))}
  </div>
);
