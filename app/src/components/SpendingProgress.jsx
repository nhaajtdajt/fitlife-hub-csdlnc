import { tien } from "../lib/format.js";

/* Thanh đòn: mỗi bánh 5 triệu, khóa tạ ở mốc 20 và 50 triệu */
export function SpendingProgress({ chiTieu, hang }) {
  const banh = Array.from({ length: 10 }, (_, i) => Math.max(0, Math.min(1, (chiTieu - i * 5e6) / 5e6)));
  const x = (i) => 40 + i * 34 + (i >= 4 ? 16 : 0);
  const con = chiTieu < 2e7 ? ["Gold", 2e7 - chiTieu] : chiTieu < 5e7 ? ["Platinum", 5e7 - chiTieu] : null;
  return (
    <figure className="don">
      <svg viewBox="0 0 430 118" role="img" aria-label={`Chi tiêu trong năm ${tien(chiTieu)}, hạng ${hang}`}>
        <rect x="0" y="50" width="424" height="8" rx="2" className="don-thanh" />
        <rect x="22" y="38" width="10" height="32" rx="2" className="don-co" />
        {banh.map((t, i) => {
          const h = 46 + i * 5;
          return (
            <g key={i}>
              {t < 1 && <rect x={x(i)} y={54 - h / 2} width="28" height={h} rx="4" className="banh-trong" />}
              {t > 0 && (
                <rect
                  x={x(i)}
                  y={54 - h / 2}
                  width={Math.max(3, 28 * t)}
                  height={h}
                  rx={t < 0.3 ? 1 : 4}
                  className={i < 4 ? "banh moc1" : "banh moc2"}
                />
              )}
            </g>
          );
        })}
        {[
          [176, 2e7, "Gold 20 tr"],
          [396, 5e7, "Platinum 50 tr"],
        ].map(([cx, m, ten]) => (
          <g key={ten} className={chiTieu >= m ? "khoa dat" : "khoa"}>
            <rect x={cx} y="40" width="10" height="28" rx="2" />
            <text x={cx + 5} y="114" textAnchor={m === 5e7 ? "end" : "middle"} dx={m === 5e7 ? 26 : 0}>
              {ten}
            </text>
          </g>
        ))}
      </svg>
      <figcaption>
        {con ? (
          <>
            Còn <b>{tien(con[1])}</b> nữa để lên {con[0]}
          </>
        ) : (
          "Đã ở hạng cao nhất của năm"
        )}
      </figcaption>
    </figure>
  );
}
