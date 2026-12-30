import { so } from "../lib/format.js";

export function Table({ cot, dong, khoa, chon, dangChon, trong = "Không có dữ liệu.", toiDa = 200 }) {
  if (!dong?.length) return <p className="trong">{trong}</p>;
  return (
    <div className="cuon">
      <table>
        <thead>
          <tr>
            {cot.map((c) => (
              <th key={c.ten} className={c.phai ? "phai" : undefined} scope="col">
                {c.ten}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {dong.slice(0, toiDa).map((d, i) => (
            <tr
              key={khoa ? khoa(d) : i}
              className={dangChon != null && khoa(d) === dangChon ? "dang-chon" : undefined}
            >
              {cot.map((c, j) => (
                <td key={c.ten} className={c.phai ? "phai" : undefined}>
                  {chon && j === 0 ? (
                    <button className="nut-chu" onClick={() => chon(d)}>
                      {c.o(d)}
                    </button>
                  ) : (
                    c.o(d)
                  )}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
      {dong.length > toiDa && (
        <p className="trong">
          Đang hiện {so(toiDa)} trong {so(dong.length)} dòng. Lọc thêm để thu gọn.
        </p>
      )}
    </div>
  );
}
