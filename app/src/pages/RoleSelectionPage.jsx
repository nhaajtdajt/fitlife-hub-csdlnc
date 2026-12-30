import { useState } from "react";
import { roles } from "../config/roles.js";
import { useQuery } from "../hooks/useQuery.js";
import { SelectField } from "../components/Fields.jsx";
import { MemberSearch } from "../components/MemberSearch.jsx";
import { QueryState } from "../components/Page.jsx";
import { branchApi } from "../api/branch.api.js";
import { employeeApi } from "../api/employee.api.js";

export default function RoleSelectionPage({ vao }) {
  const cn = useQuery(branchApi.listBranches);
  const [vt, datVt] = useState("le-tan");
  const [maCN, datCN] = useState(1);
  const v = roles[vt];
  const nv = useQuery(employeeApi.listEmployees, { MaCN: maCN }, !!v.cv);
  return (
    <main className="cua">
      <section className="cua-trai" aria-hidden="true">
        <svg viewBox="0 0 520 520">
          {[
            [250, "xanh"],
            [196, "vang"],
            [146, "do"],
            [100, "la"],
          ].map(([r, m]) => (
            <circle key={m} cx="260" cy="260" r={r} className={"to " + m} />
          ))}
          <circle cx="260" cy="260" r="58" className="to thep" />
          <circle cx="260" cy="260" r="24" className="to lo" />
        </svg>
      </section>
      <section className="cua-phai">
        <h1>FitLife Hub</h1>
        <p>
          Bản demo đồ án, không cần mật khẩu. Mỗi tab trình duyệt giữ một vai trò riêng, nên mở hai tab để thử hai
          người dùng cùng lúc.
        </p>
        <fieldset className="chon-vt">
          <legend>Bạn vào với vai trò nào?</legend>
          {Object.entries(roles).map(([k, x]) => (
            <label key={k}>
              <input type="radio" name="vt" checked={vt === k} onChange={() => datVt(k)} />
              <span>
                <b>{x.ten}</b>
                {x.mo}
              </span>
            </label>
          ))}
        </fieldset>
        {vt === "hoi-vien" ? (
          <MemberSearch
            nhan="Bạn là hội viên nào?"
            nut="Vào"
            xong={(h) => vao({ vt, MaCN: h.MaCN, MaHV: h.MaHV, ten: h.HoTen })}
          />
        ) : (
          <QueryState t={cn}>
            {([ds]) => (
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  const MaNV = Number(new FormData(e.target).get("nv")) || null;
                  vao({ vt, MaCN: maCN, MaNV, ten: nv.dl?.[0].find((n) => n.MaNV === MaNV)?.HoTen ?? v.ten });
                }}
              >
                {v.cv && (
                  <SelectField
                    nhan="Chi nhánh"
                    value={maCN}
                    onChange={(e) => datCN(Number(e.target.value))}
                    ds={ds.map((c) => [c.MaCN, c.TenCN])}
                  />
                )}
                {v.cv && nv.loi && <QueryState t={nv} />}
                {v.cv && (
                  <SelectField
                    nhan="Nhân viên"
                    name="nv"
                    ds={(nv.dl?.[0] ?? [])
                      .filter((n) => v.cv.includes(n.ChucVu))
                      .map((n) => [n.MaNV, `${n.HoTen} (${n.ChucVu})`])}
                  />
                )}
                <button className="nut lon" disabled={v.cv && !nv.dl}>
                  Vào làm việc
                </button>
              </form>
            )}
          </QueryState>
        )}
      </section>
    </main>
  );
}
