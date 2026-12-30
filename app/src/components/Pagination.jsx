import { so } from "../lib/format.js";
import { Field } from "./Fields.jsx";

export function SearchField({ t, nhan = "Tên hoặc mã" }) {
  return (
    <Field
      nhan={nhan}
      type="search"
      maxLength={100}
      value={t.search}
      onChange={(e) => t.setSearch(e.target.value)}
    />
  );
}

export function Pagination({ t, nhan }) {
  if (!t.meta) return null;
  const { page, pageSize, total, totalPages } = t.meta;
  const start = total ? (page - 1) * pageSize + 1 : 0;
  return (
    <nav className="phan-trang" aria-label={nhan}>
      <span aria-live="polite">
        {so(start)}–{so(Math.min(page * pageSize, total))} / {so(total)} dòng
      </span>
      <label>
        <select
          aria-label="Số dòng mỗi trang"
          value={pageSize}
          onChange={(e) => t.setPageSize(Number(e.target.value))}
        >
          {[10, 20, 50, 100].map((n) => (
            <option key={n} value={n}>
              {n} dòng/trang
            </option>
          ))}
        </select>
      </label>
      {totalPages > 1 && (
        <form
          className="chuyen-trang"
          onSubmit={(e) => {
            e.preventDefault();
            t.setPage(Number(new FormData(e.currentTarget).get("page")));
          }}
        >
          <button type="button" className="nut nhat" disabled={page <= 1} onClick={() => t.setPage(page - 1)}>
            Trước
          </button>
          <label>
            Trang{" "}
            <input
              key={page}
              name="page"
              type="number"
              min={1}
              max={totalPages}
              defaultValue={page}
              required
            />
          </label>
          <span>/ {so(totalPages)}</span>
          <button className="nut nhat">Đi</button>
          <button
            type="button"
            className="nut nhat"
            disabled={page >= totalPages}
            onClick={() => t.setPage(page + 1)}
          >
            Sau
          </button>
        </form>
      )}
    </nav>
  );
}
