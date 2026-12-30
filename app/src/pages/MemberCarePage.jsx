import { useState } from "react";
import { useSession } from "../context/session.js";
import { useQuery } from "../hooks/useQuery.js";
import { so } from "../lib/format.js";
import { ngay } from "../lib/dates.js";
import { Table } from "../components/Table.jsx";
import { Page, Tabs, QueryState } from "../components/Page.jsx";
import { memberApi } from "../api/member.api.js";

export default function MemberCarePage() {
  const { MaCN, cn } = useSession();
  const [tab, dat] = useState("het");
  const t = useQuery(tab === "het" ? memberApi.listExpiringMemberships : memberApi.listInactiveMembers, { MaCN });
  return (
    <Page tieuDe="Chăm sóc hội viên" moTa={`Hội viên đăng ký tại ${cn?.TenCN}`}>
      <Tabs
        chon={tab}
        dat={dat}
        ds={[
          ["het", "Hết hạn trong 7 ngày"],
          ["lau", "Chưa quay lại 30 ngày"],
        ]}
      />
      <QueryState t={t}>
        {([ds]) => (
          <>
            <p>
              {so(ds.length)} hội viên{" "}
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
          </>
        )}
      </QueryState>
    </Page>
  );
}
