import { memberApi } from "../api/member.api.js";
import { useQuery } from "../hooks/useQuery.js";
import { so, tien } from "../lib/format.js";
import { ngay } from "../lib/dates.js";
import { TypeBadge } from "./Badges.jsx";
import { SpendingProgress } from "./SpendingProgress.jsx";
import { Page, QueryState } from "./Page.jsx";

export function CheckoutReceipt({ receipt, onNext }) {
  const { MaHD, thu, truoc } = receipt;
  const profile = useQuery(memberApi.getMember, { MaHV: truoc.MaHV });
  return (
    <Page
      tieuDe={`Đã thu ${tien(thu)}`}
      moTa={`Hóa đơn ${MaHD}, hội viên ${truoc.HoTen}`}
      phai={
        <button className="nut" onClick={onNext}>
          Bán đơn tiếp theo
        </button>
      }
    >
      <QueryState t={profile}>
        {([[sau], goi]) => {
          if (!sau) return <p role="alert">Chưa tìm thấy hồ sơ sau khi thanh toán.</p>;
          const cu = new Set(truoc.goi.map((g) => g.MaGHV));
          const moi = goi.filter((g) => !cu.has(g.MaGHV));
          return (
            <div className="hai-cot">
              <section>
                <h2>{sau.Hang !== truoc.Hang ? `Lên hạng ${sau.Hang}` : `Hạng ${sau.Hang}`}</h2>
                <p>
                  Chi tiêu trong năm từ {tien(truoc.TongChiTieu)} lên <b>{tien(sau.TongChiTieu)}</b>. Cộng{" "}
                  <b>{so(sau.DiemTichLuy - truoc.DiemTichLuy)} điểm</b>, tổng {so(sau.DiemTichLuy)} điểm.
                </p>
                <SpendingProgress chiTieu={sau.TongChiTieu} hang={sau.Hang} />
              </section>
              <section>
                <h2>{moi.length ? `${moi.length} gói vừa tạo` : "Đơn này không có gói tập"}</h2>
                <ul className="goi-moi">
                  {moi.map((g) => (
                    <li key={g.MaGHV}>
                      <TypeBadge loai={g.LoaiHangMuc} />
                      <b>{g.TenSanPham}</b>
                      <span>
                        Mã {g.MaGHV}, dùng đến {ngay(g.NgayHetHan)}
                        {g.SoBuoiConLai != null && `, ${g.SoBuoiConLai} buổi`}
                      </span>
                    </li>
                  ))}
                </ul>
              </section>
            </div>
          );
        }}
      </QueryState>
    </Page>
  );
}
