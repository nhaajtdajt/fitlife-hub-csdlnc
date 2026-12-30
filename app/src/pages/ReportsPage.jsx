import { useState } from "react";
import { useSession } from "../context/session.js";
import { useQuery } from "../hooks/useQuery.js";
import { so, tien, gonTien } from "../lib/format.js";
import { ngay, homNay, thangTruoc } from "../lib/dates.js";
import { Field, SelectField } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { TierBadge } from "../components/Badges.jsx";
import { Page, Tabs, QueryState } from "../components/Page.jsx";
import { BarChart } from "../components/BarChart.jsx";
import { appointmentApi } from "../api/appointment.api.js";
import { commissionApi } from "../api/commission.api.js";
import { employeeApi } from "../api/employee.api.js";
import { memberApi } from "../api/member.api.js";
import { reportApi } from "../api/report.api.js";

const dauThang = () => homNay().slice(0, 8) + "01";
const LocNgay = ({ v, dat, children }) => (
  <div className="loc">
    <Field
      nhan="Từ ngày"
      type="date"
      value={v.Tu}
      max={v.Den}
      onChange={(e) => e.target.value && dat({ ...v, Tu: e.target.value })}
    />
    <Field
      nhan="Đến ngày"
      type="date"
      value={v.Den}
      min={v.Tu}
      onChange={(e) => e.target.value && dat({ ...v, Den: e.target.value })}
    />
    {children}
  </div>
);

function DoanhThu({ cn }) {
  const { chiNhanh } = useSession();
  const [v, dat] = useState({ Tu: homNay(-365).slice(0, 8) + "01", Den: homNay() });
  const [Ky, datKy] = useState("thang");
  const t = useQuery(reportApi.getRevenueByPeriod, { ...v, Ky, MaCN: cn });
  const nhan = (k) =>
    ({
      ngay: ngay(k),
      thang: `${k.slice(5, 7)}/${k.slice(0, 4)}`,
      quy: `Quý ${Math.ceil(Number(k.slice(5, 7)) / 3)}/${k.slice(0, 4)}`,
      nam: k.slice(0, 4),
    })[Ky];
  return (
    <>
      <LocNgay v={v} dat={dat}>
        <SelectField
          nhan="Gộp theo"
          value={Ky}
          onChange={(e) => datKy(e.target.value)}
          ds={[
            ["ngay", "Ngày"],
            ["thang", "Tháng"],
            ["quy", "Quý"],
            ["nam", "Năm"],
          ]}
        />
      </LocNgay>
      <QueryState t={t}>
        {([ds]) => {
          const gop = (k) => [...ds.reduce((m, d) => m.set(d[k], (m.get(d[k]) ?? 0) + d.ThucThu), new Map())];
          const tong = ds.reduce((s, d) => s + d.ThucThu, 0);
          return (
            <>
              <p className="so-lon">
                {gonTien(tong)}
                <small>thực thu sau giảm giá, {so(ds.reduce((s, d) => s + d.SoDon, 0))} hóa đơn</small>
              </p>
              <div className="hai-cot">
                <section>
                  <h2>Theo {{ ngay: "ngày", thang: "tháng", quy: "quý", nam: "năm" }[Ky]}</h2>
                  <div className="cuon cao">
                    <BarChart
                      dinhDang={tien}
                      ds={gop("Ky").map(([k, gt]) => ({ ten: nhan(k), gt, nhan: gonTien(gt) }))}
                    />
                  </div>
                </section>
                {!cn && (
                  <section>
                    <h2>Theo chi nhánh</h2>
                    <BarChart
                      dinhDang={tien}
                      ds={gop("MaCN")
                        .sort((a, b) => b[1] - a[1])
                        .map(([k, gt]) => ({
                          ten: chiNhanh.find((c) => c.MaCN === k)?.TenCN ?? k,
                          gt,
                          nhan: gonTien(gt),
                        }))}
                    />
                  </section>
                )}
              </div>
            </>
          );
        }}
      </QueryState>
    </>
  );
}
function HangMuc({ cn }) {
  const [v, dat] = useState({ Tu: homNay(-180), Den: homNay() });
  const [loai, datLoai] = useState("");
  const [xep, datXep] = useState("tien");
  const t = useQuery(reportApi.getRevenue, { ...v, MaCN: cn, Loai: loai || null });
  return (
    <>
      <LocNgay v={v} dat={dat}>
        <SelectField
          nhan="Loại"
          value={loai}
          onChange={(e) => datLoai(e.target.value)}
          ds={[["", "Tất cả"], ...["Gym", "Yoga", "PT", "Spa", "Vé lượt", "Sản phẩm"].map((x) => [x, x])]}
        />
        <SelectField
          nhan="Xếp theo"
          value={xep}
          onChange={(e) => datXep(e.target.value)}
          ds={[
            ["tien", "Doanh thu"],
            ["sl", "Số lượng bán"],
          ]}
        />
      </LocNgay>
      <QueryState t={t}>
        {([, ds]) => {
          const m = new Map();
          for (const d of ds) {
            const x = m.get(d.MaHM) ?? { ten: d.TenSanPham, tien: 0, sl: 0 };
            x.tien += d.TruocGiam;
            x.sl += d.DaBan;
            m.set(d.MaHM, x);
          }
          const top = [...m.values()].sort((a, b) => b[xep] - a[xep]).slice(0, 15);
          return top.length ? (
            <>
              <h2>15 hàng mục {xep === "tien" ? "doanh thu cao nhất" : "bán chạy nhất"}</h2>
              <p>Tính theo giá bán trước giảm giá, vì giảm giá áp dụng cho cả hóa đơn.</p>
              <BarChart
                dinhDang={xep === "tien" ? tien : so}
                ds={top.map((x) => ({
                  ten: x.ten,
                  gt: x[xep],
                  nhan: xep === "tien" ? gonTien(x.tien) : so(x.sl),
                }))}
              />
            </>
          ) : (
            <p className="trong">Kỳ này chưa bán được gì.</p>
          );
        }}
      </QueryState>
    </>
  );
}
function LapDay({ cn }) {
  const { chiNhanh } = useSession();
  const [Ngay, dat] = useState(homNay(-1));
  const t = useQuery(reportApi.getOccupancy, { Ngay, MaCN: cn });
  const buoc = (x) => (x === 0 ? 0 : Math.min(5, 1 + Math.floor(x / 20)));
  return (
    <>
      <div className="loc">
        <Field
          nhan="Ngày"
          type="date"
          value={Ngay}
          max={homNay()}
          onChange={(e) => e.target.value && dat(e.target.value)}
        />
        <p className="thang-mau" aria-label="Thang màu tỷ lệ lấp đầy">
          <span>0%</span>
          {[0, 1, 2, 3, 4, 5].map((n) => (
            <i key={n} className={"nhiet n" + n} />
          ))}
          <span>từ 80%</span>
        </p>
      </div>
      <QueryState t={t}>
        {([ds]) => {
          const gio = Array.from({ length: 18 }, (_, i) => i + 6);
          return (
            <div className="cuon">
              <table className="nhiet-bang">
                <thead>
                  <tr>
                    <th scope="col">Chi nhánh</th>
                    {gio.map((g) => (
                      <th key={g} scope="col">
                        {g}h
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {chiNhanh
                    .filter((c) => !cn || c.MaCN === cn)
                    .map((c) => (
                      <tr key={c.MaCN}>
                        <th scope="row">{c.TenCN}</th>
                        {gio.map((g) => {
                          const d = ds.find((x) => x.MaCN === c.MaCN && x.Gio === g);
                          return (
                            <td
                              key={g}
                              className={"nhiet n" + buoc(d?.TyLe ?? 0)}
                              title={`${c.TenCN}, ${g} giờ: ${so(d?.SoNguoi)} người, ${so(d?.TyLe)}% sức chứa`}
                            >
                              {d?.TyLe ? Math.round(d.TyLe) : ""}
                            </td>
                          );
                        })}
                      </tr>
                    ))}
                </tbody>
              </table>
            </div>
          );
        }}
      </QueryState>
      <p className="trong">Phần trăm sức chứa tại đúng giờ đó. Rê chuột vào ô để xem số người.</p>
    </>
  );
}
function PhanHang() {
  const t = useQuery(memberApi.getTierDistribution);
  return (
    <QueryState t={t}>
      {([ds]) => (
        <>
          <p>Tính trên {so(ds.reduce((s, d) => s + d.SoHoiVien, 0))} hội viên, theo chi tiêu trong năm nay.</p>
          <Table
            dong={ds}
            khoa={(d) => d.Hang}
            cot={[
              { ten: "Hạng", o: (d) => <TierBadge hang={d.Hang} /> },
              { ten: "Hội viên", phai: true, o: (d) => so(d.SoHoiVien) },
              { ten: "Tỷ lệ", phai: true, o: (d) => so(d.TyLe) + "%" },
            ]}
          />
          <BarChart ds={ds.map((d) => ({ ten: d.Hang, gt: d.SoHoiVien, nhan: so(d.TyLe) + "%" }))} />
        </>
      )}
    </QueryState>
  );
}
function HoaHong({ cn }) {
  const [k, dat] = useState(thangTruoc);
  const t = useQuery(commissionApi.getCommissions, { ...k, MaCN: cn });
  return (
    <>
      <div className="loc">
        <Field
          nhan="Tháng"
          type="month"
          value={`${k.Nam}-${String(k.Thang).padStart(2, "0")}`}
          max={homNay().slice(0, 7)}
          onChange={(e) => {
            const [Nam, Thang] = e.target.value.split("-").map(Number);
            if (Nam) dat({ Nam, Thang });
          }}
        />
      </div>
      <QueryState t={t}>
        {([[tong], ds]) => {
          const nhieu = new Set(ds.map((d) => d.MaNV).filter((m, i, a) => a.indexOf(m) !== i));
          return (
            <>
              <p className="so-lon">
                {tien(tong.TienTuBuoiHopLe ?? 0)}
                <small>
                  {so(tong.SoBuoi)} buổi hoàn thành
                  {tong.TamTinh ? ", số tạm tính vì tháng chưa kết thúc hoặc còn lịch chờ" : ""}
                  {tong.SoBatThuong ? `, ${so(tong.SoBatThuong)} buổi bất thường` : ""}
                </small>
              </p>
              {nhieu.size > 0 && (
                <p>
                  {so(nhieu.size)} PT dạy ở hai chi nhánh trong tháng. Mỗi buổi tính theo chi nhánh và mức hoa hồng
                  tại ngày dạy.
                </p>
              )}
              <Table
                dong={[...ds].sort((a, b) => nhieu.has(b.MaNV) - nhieu.has(a.MaNV) || a.MaNV - b.MaNV)}
                khoa={(d) => d.MaNV + "-" + d.MaCN}
                trong="Tháng này chưa có buổi PT nào hoàn thành."
                cot={[
                  { ten: "PT", o: (d) => d.HoTen },
                  { ten: "Mã", phai: true, o: (d) => d.MaNV },
                  {
                    ten: "Chi nhánh dạy",
                    o: (d) => (
                      <>
                        {d.TenCN}
                        {nhieu.has(d.MaNV) && <span className="mo"> (có điều chuyển)</span>}
                      </>
                    ),
                  },
                  { ten: "Số buổi", phai: true, o: (d) => so(d.SoBuoi) },
                  { ten: "Hoa hồng", phai: true, o: (d) => tien(d.TienTuBuoiHopLe) },
                ]}
              />
            </>
          );
        }}
      </QueryState>
    </>
  );
}
function HieuSuat({ cn }) {
  const { chiNhanh } = useSession();
  const [MaCN, datCN] = useState(cn ?? 1);
  const [v, dat] = useState({ Tu: homNay(-30), Den: homNay() });
  const t = useQuery(appointmentApi.getTrainerPerformance, { ...v, MaCN });
  const nv = useQuery(employeeApi.listEmployees, { ChucVu: "PT", GomDaNghi: true });
  const ten = (m) => nv.dl?.[0].find((n) => n.MaNV === m)?.HoTen ?? m;
  return (
    <>
      <LocNgay v={v} dat={dat}>
        {!cn && (
          <SelectField
            nhan="Chi nhánh"
            value={MaCN}
            onChange={(e) => datCN(Number(e.target.value))}
            ds={chiNhanh.map((c) => [c.MaCN, c.TenCN])}
          />
        )}
      </LocNgay>
      <QueryState t={t}>
        {([ds]) => (
          <Table
            dong={[...ds].sort((a, b) => b.SoBuoi - a.SoBuoi)}
            khoa={(d) => d.MaNV}
            trong="Chưa có buổi PT nào hoàn thành trong kỳ."
            cot={[
              { ten: "PT", o: (d) => ten(d.MaNV) },
              { ten: "Mã", phai: true, o: (d) => d.MaNV },
              { ten: "Buổi đã dạy", phai: true, o: (d) => so(d.SoBuoi) },
              { ten: "Lượt đánh giá", phai: true, o: (d) => so(d.SoDanhGia) },
              {
                ten: "Điểm trung bình",
                phai: true,
                o: (d) => (d.DiemTB == null ? "Chưa có" : `${so(Math.round(d.DiemTB * 10) / 10)} / 5`),
              },
            ]}
          />
        )}
      </QueryState>
    </>
  );
}
const ds = [
  ["dt", "Doanh thu", DoanhThu],
  ["hm", "Hàng mục", HangMuc],
  ["ld", "Lấp đầy", LapDay],
  ["hh", "Hoa hồng PT", HoaHong],
  ["hs", "Hiệu suất PT", HieuSuat],
  ["h", "Phân bổ hạng", PhanHang],
];
export default function ReportsPage() {
  const { MaCN, toanHe, cn } = useSession();
  const [tab, dat] = useState("dt");
  const T = ds.find(([k]) => k === tab)[2];
  return (
    <Page tieuDe="Báo cáo" moTa={toanHe ? "Toàn hệ thống" : cn?.TenCN}>
      <Tabs chon={tab} dat={dat} ds={ds.filter(([k]) => toanHe || k !== "h").map(([k, t]) => [k, t])} />
      <T cn={toanHe ? null : MaCN} />
    </Page>
  );
}
