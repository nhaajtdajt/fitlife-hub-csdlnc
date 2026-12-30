import { useRef, useState } from "react";
import { Check, X } from "lucide-react";
import { useSession } from "../context/session.js";
import { usePagedQuery } from "../hooks/usePagedQuery.js";
import { Pagination, SearchField } from "../components/Pagination.jsx";
import { so } from "../lib/format.js";
import { ngayGio } from "../lib/dates.js";
import { Field } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { Page, QueryState } from "../components/Page.jsx";
import { checkinApi } from "../api/checkin.api.js";

export default function CheckinPage() {
  const { MaCN, cn } = useSession();
  const [device, setDevice] = useState("");
  const ht = usePagedQuery(checkinApi.listPresentMembers, { MaCN, ThietBi: device || null });
  const [kq, dat] = useState(null);
  const [dang, datDang] = useState(false);
  const o = useRef();
  const quet = async (huong) => {
    const MaGHV = Number(o.current.value);
    if (!MaGHV) return o.current.focus();
    datDang(true);
    const t0 = performance.now();
    try {
      if (huong === "vao") {
        await checkinApi.checkIn({ MaGHV, MaCN, ThietBi: "Cổng 1" });
        dat({ ok: true, chu: "Mời vào", phu: `Gói ${MaGHV}`, ms: performance.now() - t0 });
      } else {
        const [[r]] = await checkinApi.checkOut({ MaGHV, ThietBi: "Cổng 2" });
        dat({
          ok: true,
          chu: "Hẹn gặp lại",
          phu: r.SoPhienDong ? `Đã đóng ${r.SoPhienDong} phiên` : "Không có phiên nào đang mở",
          ms: performance.now() - t0,
        });
      }
      ht.taiLai();
    } catch (e) {
      dat({ ok: false, chu: huong === "vao" ? "Chưa vào được" : "Chưa ghi được", phu: e.message });
    }
    datDang(false);
    o.current?.select();
  };
  return (
    <Page tieuDe="Cổng ra vào" moTa={cn && `${cn.TenCN}, mở cửa ${cn.GioMoCua} đến ${cn.GioDongCua}`}>
      <div className="cong">
        <form
          className="cong-quet"
          onSubmit={(e) => {
            e.preventDefault();
            quet("vao");
          }}
        >
          <Field nhan="Mã gói trên QR">
            {(id) => (
              <input
                id={id}
                ref={o}
                inputMode="numeric"
                pattern="[0-9]{1,9}"
                autoFocus
                autoComplete="off"
                placeholder="Quét hoặc gõ mã gói"
              />
            )}
          </Field>
          <div className="hang-nut">
            <button className="nut lon" disabled={dang}>
              Quét vào
            </button>
            <button type="button" className="nut nhat lon" disabled={dang} onClick={() => quet("ra")}>
              Quét ra
            </button>
          </div>
        </form>
        <div className={"den " + (kq ? (kq.ok ? "mo" : "chan") : "")} role="status">
          {kq ? (
            <>
              {kq.ok ? <Check size={56} aria-hidden="true" /> : <X size={56} aria-hidden="true" />}
              <b>{kq.chu}</b>
              <span>{kq.phu}</span>
              {kq.ms && <small>Xử lý trong {Math.round(kq.ms)} ms, tính cả đường truyền</small>}
            </>
          ) : (
            <span>Chờ quét mã</span>
          )}
        </div>
      </div>
      <h2>
        Đang có mặt{" "}
        {ht.dl && (
          <>
            {so(ht.meta.present)}
            {cn && ` trên sức chứa ${so(cn.SucChua)}`}
          </>
        )}
      </h2>
      <form
        className="loc"
        onSubmit={(e) => {
          e.preventDefault();
          setDevice(new FormData(e.currentTarget).get("device").trim());
        }}
      >
        <SearchField t={ht} nhan="Tên, mã hội viên hoặc mã gói" />
        <Field nhan="Tên cổng vào" name="device" maxLength={100} placeholder="Tất cả" />
        <button className="nut nhat">Lọc theo cổng</button>
      </form>
      <QueryState t={ht}>
        {([ds]) => (
          <>
            <Table
              dong={ds}
              khoa={(d) => d.MaCI}
              trong="Không có hội viên nào khớp."
              cot={[
                { ten: "Hội viên", o: (d) => d.HoTen },
                { ten: "Mã hội viên", phai: true, o: (d) => d.MaHV },
                { ten: "Mã gói", phai: true, o: (d) => d.MaGHV },
                { ten: "Vào lúc", o: (d) => ngayGio(d.ThoiGianVao) },
                { ten: "Qua cổng", o: (d) => d.ThietBiVao },
              ]}
            />
            <Pagination t={ht} nhan="Hội viên đang có mặt" />
          </>
        )}
      </QueryState>
    </Page>
  );
}
