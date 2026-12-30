import { useState } from "react";
import { useNavigate, useSearchParams } from "react-router-dom";
import { useSession } from "../context/session.js";
import { useAction } from "../hooks/useAction.js";
import { so, tien } from "../lib/format.js";
import { ngay, homNay } from "../lib/dates.js";
import { Field, SelectField } from "../components/Fields.jsx";
import { MembershipTable, PointsHistory } from "../components/MemberDetails.jsx";
import { MemberSearch } from "../components/MemberSearch.jsx";
import { TierBadge } from "../components/Badges.jsx";
import { SpendingProgress } from "../components/SpendingProgress.jsx";
import { Modal } from "../components/Modal.jsx";
import { Page, Tabs } from "../components/Page.jsx";
import { memberApi } from "../api/member.api.js";

function MauHoiVien({ hv, xong }) {
  const { MaNV } = useSession();
  const [goi, dang] = useAction();
  const gui = async (e) => {
    e.preventDefault();
    const f = new FormData(e.target),
      g = (k) => f.get(k).trim();
    const chung = { HoTen: g("HoTen"), SDT: g("SDT"), Email: g("Email") || null };
    const kq = hv
      ? await goi(memberApi.updateMember, { MaHV: hv.MaHV, ...chung }, "Đã lưu thông tin hội viên.")
      : await goi(
          memberApi.registerMember,
          { ...chung, CCCD: g("CCCD"), GioiTinh: g("GioiTinh"), NgaySinh: g("NgaySinh"), MaNV },
          (k) => `Đã đăng ký, mã hội viên ${k[0][0].MaHV}.`,
        );
    if (kq) xong(hv ? hv.MaHV : kq[0][0].MaHV);
  };
  return (
    <form className="mau" onSubmit={gui}>
      <Field nhan="Họ tên" name="HoTen" defaultValue={hv?.HoTen} required maxLength={100} />
      <Field
        nhan="Số điện thoại"
        name="SDT"
        defaultValue={hv?.SDT}
        required
        pattern="0[0-9]{9}"
        title="10 chữ số, bắt đầu bằng 0"
        inputMode="numeric"
      />
      <Field
        nhan="Email"
        name="Email"
        type="email"
        defaultValue={hv?.Email ?? ""}
        maxLength={100}
        goiY="Có thể để trống."
      />
      {!hv && (
        <>
          <Field nhan="CCCD" name="CCCD" required pattern="[0-9]{12}" title="12 chữ số" inputMode="numeric" />
          <SelectField nhan="Giới tính" name="GioiTinh" ds={["Nam", "Nữ", "Khác"].map((x) => [x, x])} />
          <Field nhan="Ngày sinh" name="NgaySinh" type="date" required max={homNay(-1)} />
        </>
      )}
      <button className="nut" disabled={dang}>
        {hv ? "Lưu thông tin" : "Đăng ký hội viên"}
      </button>
    </form>
  );
}

export default function MembersPage() {
  const [sp, datSp] = useSearchParams();
  const [hv, dat] = useState(null);
  const [hop, datHop] = useState(null);
  const [tab, datTab] = useState("goi");
  const [lan, tang] = useState(0);
  const di = useNavigate();
  const ma = sp.get("ma");
  const xem = (m) => {
    dat(null);
    datHop(null);
    datSp({ ma: String(m) });
    tang((n) => n + 1);
  };
  return (
    <Page
      tieuDe="Hội viên"
      phai={
        <button className="nut nhat" onClick={() => datHop("moi")}>
          Đăng ký hội viên mới
        </button>
      }
    >
      <MemberSearch
        key={lan}
        tuDong={ma === String(hv?.MaHV) ? null : ma}
        xong={(h) => {
          dat(h);
          datTab("goi");
          if (String(h.MaHV) !== ma) datSp({ ma: String(h.MaHV) }, { replace: true });
        }}
      />
      {hv ? (
        <article>
          <div className="hv-dau">
            <div>
              <h2>{hv.HoTen}</h2>
              <TierBadge hang={hv.Hang} />
              <dl className="tt">
                <div>
                  <dt>Mã hội viên</dt>
                  <dd>{hv.MaHV}</dd>
                </div>
                <div>
                  <dt>Điện thoại</dt>
                  <dd>{hv.SDT}</dd>
                </div>
                <div>
                  <dt>Email</dt>
                  <dd>{hv.Email ?? "Chưa có"}</dd>
                </div>
                <div>
                  <dt>Đăng ký tại</dt>
                  <dd>
                    {hv.TenCN}, {ngay(hv.NgayDangKy)}
                  </dd>
                </div>
              </dl>
              <div className="hang-nut">
                <button className="nut" onClick={() => di("/ban-hang?hv=" + hv.MaHV)}>
                  Bán gói cho hội viên này
                </button>
                <button className="nut nhat" onClick={() => datHop("sua")}>
                  Sửa thông tin
                </button>
              </div>
            </div>
            <div className="hv-don">
              <p className="so-lon">
                {tien(hv.TongChiTieu)}
                <small>chi tiêu trong năm, {so(hv.DiemTichLuy)} điểm tích lũy</small>
              </p>
              <SpendingProgress chiTieu={hv.TongChiTieu} hang={hv.Hang} />
            </div>
          </div>
          <Tabs
            chon={tab}
            dat={datTab}
            ds={[
              ["goi", "Gói còn hiệu lực"],
              ["diem", "Lịch sử điểm"],
            ]}
          />
          {tab === "goi" ? <MembershipTable goi={hv.goi} /> : <PointsHistory MaHV={hv.MaHV} />}
        </article>
      ) : (
        <p className="trong">
          Tìm hội viên để xem hạng, điểm và các gói đang dùng. Dữ liệu mẫu có mã từ 1 đến 120.000, ví dụ 60030.
        </p>
      )}
      {hop && (
        <Modal
          tieuDe={hop === "moi" ? "Đăng ký hội viên mới" : "Sửa thông tin hội viên"}
          dong={() => datHop(null)}
        >
          <MauHoiVien hv={hop === "sua" ? hv : null} xong={xem} />
        </Modal>
      )}
    </Page>
  );
}
