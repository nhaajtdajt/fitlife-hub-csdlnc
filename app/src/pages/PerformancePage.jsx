import { useState } from "react";
import { useQuery } from "../hooks/useQuery.js";
import { useAction } from "../hooks/useAction.js";
import { so, tien } from "../lib/format.js";
import { ngay, thangTruoc } from "../lib/dates.js";
import { Table } from "../components/Table.jsx";
import { Page, QueryState } from "../components/Page.jsx";
import { performanceApi } from "../api/performance.api.js";

const bai = [
  ["hang", "Xét hạng khi thanh toán", "Vấn đề 4", "Cộng lại hóa đơn trong năm", "Đọc tổng đã lưu sẵn"],
  [
    "doanhthu",
    "Doanh thu tháng trước của chi nhánh 1",
    "Vấn đề 3",
    "Đọc bảng hóa đơn",
    "Đọc bảng tổng hợp theo ngày",
  ],
  ["lichpt", "Tìm giờ bận của một PT", "Vấn đề 2", "Quét bảng lịch hẹn", "Tìm theo chỉ mục PT, ngày, giờ"],
  [
    "goi",
    "Tìm gói còn hạn của một hội viên",
    "Tra cứu tại quầy",
    "Quét bảng gói",
    "Tìm theo chỉ mục hội viên, ngày hết hạn",
  ],
];
const ms = (n) => (n < 1 ? "dưới 1 ms" : so(Math.round(n * 10) / 10) + " ms");

function So({ ma, ten, vd, cu, moi }) {
  const [kq, dat] = useState(null);
  const [goi, dang] = useAction();
  const max = kq && Math.max(...kq.map((k) => k.LogicalReads));
  return (
    <section className="so-sanh">
      <header>
        <div>
          <h2>{ten}</h2>
          <p>{vd}</p>
        </div>
        <button
          className="nut nhat"
          disabled={dang}
          onClick={async () => {
            const k = await goi(performanceApi.comparePlans, { Ma: ma });
            if (k) dat(k[0]);
          }}
        >
          {dang ? "Đang chạy…" : kq ? "Chạy lại" : "Chạy so sánh"}
        </button>
      </header>
      {kq ? (
        <>
          <ul>
            {kq.map((k, i) => (
              <li key={k.Cach} className={i ? "moi" : "cu"}>
                <span>{i ? moi : cu}</span>
                <span className="cn-ranh">
                  <i style={{ width: `${Math.max(0.4, (k.LogicalReads / max) * 100)}%` }} />
                </span>
                <b>{so(k.LogicalReads)} trang</b>
                <span>{ms(k.Ms)}</span>
              </li>
            ))}
          </ul>
          <p className="trong">
            {kq[0].KetQua === kq[1].KetQua
              ? "Hai cách ra cùng kết quả."
              : "Kết quả hai cách khác nhau, cần kiểm tra."}
          </p>
        </>
      ) : (
        <p className="trong">
          Cách cũ: {cu.toLowerCase()}. Cách mới: {moi.toLowerCase()}.
        </p>
      )}
    </section>
  );
}
export default function PerformancePage() {
  const k = thangTruoc();
  const hh = useQuery(performanceApi.compareCommissions, k);
  return (
    <Page
      tieuDe="Hiệu năng"
      moTa="Chạy cùng một câu hỏi theo cách cũ và cách mới, ngay trên dữ liệu đang dùng. Mỗi trang là 8 KB SQL Server phải đọc."
    >
      {bai.map(([ma, ten, vd, cu, moi]) => (
        <So key={ma} {...{ ma, ten, vd, cu, moi }} />
      ))}
      <section className="so-sanh">
        <header>
          <div>
            <h2>
              Hoa hồng tháng {k.Thang}/{k.Nam} khi PT đổi chi nhánh
            </h2>
            <p>Vấn đề 5</p>
          </div>
        </header>
        <QueryState t={hh}>
          {([[t], ds]) => (
            <>
              <p>
                Tính theo chi nhánh hiện tại thì {so(t.BuoiSaiChiNhanh)} trên {so(t.SoBuoi)} buổi bị gán sai,{" "}
                {so(t.PTBiAnhHuong)} PT bị ảnh hưởng. Tổng tiền ra <b>{tien(t.TienSai)}</b>, trong khi đúng phải là{" "}
                <b>{tien(t.TienDung)}</b>.
              </p>
              <Table
                dong={ds}
                khoa={(d) => d.MaNV}
                trong="Tháng này không có PT nào đổi chi nhánh."
                cot={[
                  { ten: "PT", o: (d) => d.HoTen },
                  { ten: "Buổi gán sai", phai: true, o: (d) => `${so(d.BuoiSai)} / ${so(d.SoBuoi)}` },
                  { ten: "Theo chi nhánh hiện tại", phai: true, o: (d) => tien(d.TienSai) },
                  { ten: "Theo chi nhánh ngày dạy", phai: true, o: (d) => tien(d.TienDung) },
                ]}
              />
            </>
          )}
        </QueryState>
      </section>
    </Page>
  );
}
