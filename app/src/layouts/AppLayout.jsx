import { useMemo } from "react";
import { NavLink, Navigate, Routes, Route, useNavigate } from "react-router-dom";
import { LogOut } from "lucide-react";
import { SessionContext } from "../context/session.js";
import { roles } from "../config/roles.js";
import { pages } from "../routes/pages.js";
import { useQuery } from "../hooks/useQuery.js";
import { QueryState } from "../components/Page.jsx";
import { branchApi } from "../api/branch.api.js";

export default function AppLayout({ phien, ra }) {
  const v = roles[phien.vt];
  const cn = useQuery(branchApi.listBranches);
  const di = useNavigate();
  const gt = useMemo(
    () => ({
      ...phien,
      chiNhanh: cn.dl?.[0] ?? [],
      cn: cn.dl?.[0].find((c) => c.MaCN === phien.MaCN),
      toanHe: phien.vt === "giam-doc",
      taiCN: cn.taiLai,
    }),
    [phien, cn.dl, cn.taiLai],
  );
  return (
    <SessionContext.Provider value={gt}>
      <div className="khung">
        <nav className="thanh" aria-label="Chức năng">
          <strong className="ten-app">FitLife Hub</strong>
          <ul>
            {v.trang.map((k) => {
              const [ten, Icon] = pages[k];
              return (
                <li key={k}>
                  <NavLink to={"/" + k}>
                    <Icon size={18} aria-hidden="true" />
                    <span>{ten}</span>
                  </NavLink>
                </li>
              );
            })}
          </ul>
          <div className="ai">
            <b>{phien.ten}</b>
            <span>
              {v.ten}
              {phien.vt !== "giam-doc" && phien.vt !== "hoi-vien" && gt.cn ? `, ${gt.cn.TenCN}` : ""}
            </span>
            <button
              className="nut-chu"
              onClick={() => {
                ra();
                di("/");
              }}
            >
              <LogOut size={15} aria-hidden="true" /> Đổi vai trò
            </button>
          </div>
        </nav>
        <main className="noi-dung">
          <QueryState t={cn}>
            {() => (
              <Routes>
                {v.trang.map((k) => {
                  const T = pages[k][2];
                  return <Route key={k} path={"/" + k} element={<T />} />;
                })}
                <Route path="*" element={<Navigate to={"/" + v.trang[0]} replace />} />
              </Routes>
            )}
          </QueryState>
        </main>
      </div>
    </SessionContext.Provider>
  );
}
