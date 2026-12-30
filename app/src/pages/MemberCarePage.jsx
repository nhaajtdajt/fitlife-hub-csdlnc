import { useState } from "react";
import { useSession } from "../context/session.js";
import { usePagedQuery } from "../hooks/usePagedQuery.js";
import { Pagination, SearchField } from "../components/Pagination.jsx";
import { so } from "../lib/format.js";
import { ngay } from "../lib/dates.js";
import { SelectField } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { Page, Tabs, QueryState } from "../components/Page.jsx";
import { memberApi } from "../api/member.api.js";

export default function MemberCarePage() {
  const { MaCN, cn } = useSession();
  const [tab, dat] = useState("het");
  const [days, setDays] = useState({ het: 7, lau: 30 });
  const t = usePagedQuery(tab === "het" ? memberApi.listExpiringMemberships : memberApi.listInactiveMembers, {
    MaCN,
    SoNgay: days[tab],
  });
  return (
    <Page tieuDe="Chăm sóc hội viên" moTa={`Hội viên đăng ký tại ${cn?.TenCN}`}>
      <Tabs
        chon={tab}
        dat={dat}
        ds={[
          ["het", "Sắp hết hạn"],
          ["lau", "Lâu chưa quay lại"],
        ]}
      />
      <div className="loc">
        <SearchField t={t} nhan="Tên hoặc mã hội viên" />
        <SelectField
          nhan={tab === "het" ? "Hết hạn trong" : "Chưa quay lại trong"}
          value={days[tab]}
          onChange={(e) => setDays({ ...days, [tab]: Number(e.target.value) })}
          ds={[7, 14, 30, 60, 90].map((n) => [n, n + " ngày"])}
        />
      </div>
      <QueryState t={t}>
        {([ds]) => (
          <>
            <p>
              {so(t.meta.total)} hội viên{" "}
              {tab === "het"
                ? "có gói Gym hoặc Yoga cuối cùng sắp hết hạn."
                : "còn gói Gym hoặc Yoga nhưng không đến tập."}
            </p>
            <Table
              dong={ds}
              khoa={(d) => d.MaHV}
              trong="Không có ai cần liên hệ."
              cot={[
                { ten: "Hội viên", o: (d) => d.HoTen },
                { ten: "Mã", phai: true, o: (d) => d.MaHV },
                { ten: "Điện thoại", o: (d) => d.SDT },
                ...(tab === "het" ? [{ ten: "Hết hạn", o: (d) => ngay(d.NgayHetHan) }] : []),
              ]}
            />
            <Pagination t={t} nhan="Chăm sóc hội viên" />
          </>
        )}
      </QueryState>
    </Page>
  );
}
