import { useSession } from "../context/session.js";
import { useQuery } from "../hooks/useQuery.js";
import { so, tien } from "../lib/format.js";
import { MembershipTable, PointsHistory } from "../components/MemberDetails.jsx";
import { TierBadge } from "../components/Badges.jsx";
import { SpendingProgress } from "../components/SpendingProgress.jsx";
import { Page, QueryState } from "../components/Page.jsx";
import { memberApi } from "../api/member.api.js";

export default function MyMembershipPage() {
  const { MaHV } = useSession();
  const t = useQuery(memberApi.getMember, { MaHV });
  return (
    <QueryState t={t}>
      {([[h], goi]) => (
        <Page tieuDe={h.HoTen} phai={<TierBadge hang={h.Hang} />}>
          <p className="so-lon">
            {tien(h.TongChiTieu)}
            <small>chi tiêu trong năm, {so(h.DiemTichLuy)} điểm tích lũy</small>
          </p>
          <SpendingProgress chiTieu={h.TongChiTieu} hang={h.Hang} />
          <h2>Gói đang dùng</h2>
          <MembershipTable goi={goi} />
          <h2>Lịch sử điểm</h2>
          <PointsHistory MaHV={MaHV} />
        </Page>
      )}
    </QueryState>
  );
}
