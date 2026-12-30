import { so } from "../lib/format.js";

export function BarChart({ ds, dinhDang = so }) {
  const max = Math.max(1, ...ds.map((d) => d.gt));
  return (
    <ul className="cot-ngang">
      {ds.map((d) => (
        <li key={d.ten} title={`${d.ten}: ${dinhDang(d.gt)}`}>
          <span className="cn-ten">{d.ten}</span>
          <span className="cn-ranh">
            <i style={{ width: `${(d.gt / max) * 100}%` }} />
          </span>
          <span className="cn-so">{d.nhan ?? dinhDang(d.gt)}</span>
        </li>
      ))}
    </ul>
  );
}
