import { useMemo, useState } from "react";
import { useSession } from "../context/session.js";
import { useToast } from "../context/ToastContext.jsx";
import { useQuery } from "../hooks/useQuery.js";
import { usePagedQuery } from "../hooks/usePagedQuery.js";
import { Pagination, SearchField } from "../components/Pagination.jsx";
import { useAction } from "../hooks/useAction.js";
import { ngay, thuTrongTuan, homNay, congNgay } from "../lib/dates.js";
import { Field, SelectField } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { MemberSearch } from "../components/MemberSearch.jsx";
import { Modal } from "../components/Modal.jsx";
import { Page, QueryState } from "../components/Page.jsx";
import { appointmentApi } from "../api/appointment.api.js";
import { employeeApi } from "../api/employee.api.js";

const tt = ["Đã đặt", "Đã hủy", "Hoàn thành"];

function LichCuaHoiVien({ MaHV, doi }) {
  const [goi, dang] = useAction();
  const { chiNhanh } = useSession();
  const [status, setStatus] = useState("");
  const [branch, setBranch] = useState("");
  const params = { MaHV, Tu: homNay(-60), Den: homNay(90), MaCN: branch || null };
  const t = usePagedQuery(appointmentApi.getTrainingHistory, {
    ...params,
    Loai: "PT",
    TrangThai: status || null,
  });
  const visits = usePagedQuery(appointmentApi.getTrainingHistory, { ...params, Loai: "Vao" });
  const [cham, datCham] = useState(null);
  const xong = () => {
    t.taiLai();
    doi?.();
  };
  return (
    <>
      <div className="loc">
        <SelectField
          nhan="Chi nhánh của lịch và lượt vào"
          value={branch}
          onChange={(e) => setBranch(e.target.value)}
          ds={[["", "Tất cả"], ...chiNhanh.map((c) => [c.MaCN, c.TenCN])]}
        />
      </div>
      <h3>Lịch PT</h3>
      <div className="loc">
        <SearchField t={t} nhan="Tên PT, mã PT hoặc mã lịch" />
        <SelectField
          nhan="Trạng thái lịch"
          value={status}
          onChange={(e) => setStatus(e.target.value)}
          ds={[["", "Tất cả"], ...tt.map((v, i) => [i, v])]}
        />
      </div>
      <QueryState t={t}>
        {([lich]) => (
          <>
            <Table
              dong={lich}
              khoa={(l) => l.MaLH}
              trong="Không có lịch PT phù hợp."
              cot={[
                { ten: "Ngày", o: (l) => `${l.ThoiGianBatDau} ${ngay(l.NgayTap)}` },
                { ten: "PT", o: (l) => `${l.TenPT} (#${l.MaNV})` },
                { ten: "Chi nhánh", o: (l) => chiNhanh.find((c) => c.MaCN === l.MaCN)?.TenCN },
                {
                  ten: "Trạng thái",
                  o: (l) => <span className={"tt" + l.TrangThai}>{tt[l.TrangThai]}</span>,
                },
                {
                  ten: "",
                  phai: true,
                  o: (l) =>
                    l.TrangThai === 0 ? (
                      <button
                        className="nut-chu"
                        disabled={dang}
                        onClick={async () => {
                          if (
                            await goi(
                              appointmentApi.cancelAppointment,
                              { MaHV, MaLH: l.MaLH },
                              "Đã hủy lịch, buổi tập được trả lại gói.",
                            )
                          )
                            xong();
                        }}
                      >
                        Hủy lịch
                      </button>
                    ) : l.TrangThai === 2 ? (
                      <button className="nut-chu" onClick={() => datCham(l)}>
                        Đánh giá
                      </button>
                    ) : null,
                },
              ]}
            />
            <Pagination t={t} nhan="Lịch hẹn PT" />
          </>
        )}
      </QueryState>
      <h3>Lượt vào phòng tập</h3>
      <div className="loc">
        <SearchField t={visits} nhan="Cổng, mã lượt vào hoặc mã gói" />
      </div>
      <QueryState t={visits}>
        {([vao]) => (
          <>
            <Table
              dong={vao}
              khoa={(v) => v.MaCI}
              trong="Không có lượt vào phù hợp trong 60 ngày qua."
              cot={[
                { ten: "Vào", o: (v) => `${v.ThoiGianVao.slice(11, 16)} ${ngay(v.ThoiGianVao)}` },
                { ten: "Ra", o: (v) => (v.ThoiGianRa ? v.ThoiGianRa.slice(11, 16) : "Đang ở trong") },
                { ten: "Chi nhánh", o: (v) => chiNhanh.find((c) => c.MaCN === v.MaCN)?.TenCN },
              ]}
            />
            <Pagination t={visits} nhan="Lượt vào phòng tập" />
          </>
        )}
      </QueryState>
      {cham && (
        <Modal tieuDe={`Đánh giá buổi ${ngay(cham.NgayTap)}`} dong={() => datCham(null)}>
          <form
            className="mau"
            onSubmit={async (e) => {
              e.preventDefault();
              const f = new FormData(e.target);
              if (
                await goi(
                  appointmentApi.rateAppointment,
                  {
                    MaHV,
                    MaLH: cham.MaLH,
                    Diem: Number(f.get("Diem")),
                    NhanXet: f.get("NhanXet").trim() || null,
                  },
                  "Đã gửi đánh giá.",
                )
              )
                datCham(null);
            }}
          >
            <SelectField
              nhan="Điểm"
              name="Diem"
              defaultValue="5"
              ds={[5, 4, 3, 2, 1].map((n) => [n, `${n} trên 5`])}
            />
            <Field nhan="Nhận xét" name="NhanXet" maxLength={1000} goiY="Có thể để trống." />
            <button className="nut" disabled={dang}>
              Gửi đánh giá
            </button>
          </form>
        </Modal>
      )}
    </>
  );
}

export default function AppointmentsPage() {
  const p = useSession();
  const tuDat = p.vt === "hoi-vien";
  const [MaCN, datCN] = useState(p.MaCN);
  const [Ngay, datNgay] = useState(homNay(1));
  const [loc, datLoc] = useState("");
  const [o, datO] = useState(null);
  const [hv, datHV] = useState(tuDat ? { MaHV: p.MaHV, HoTen: p.ten } : null);
  const [doiThu, datDoiThu] = useState(null);
  const [lan, tang] = useState(0);
  const [goi, dang] = useAction();
  const bao = useToast();
  const trong = useQuery(appointmentApi.getAvailableSlots, { MaCN, Ngay });
  const nv = useQuery(employeeApi.listEmployees, { ChucVu: "PT" });
  const cn = p.chiNhanh.find((c) => c.MaCN === MaCN);
  const gio = cn
    ? Array.from(
        { length: Number(cn.GioDongCua.slice(0, 2)) - Number(cn.GioMoCua.slice(0, 2)) },
        (_, i) => `${String(Number(cn.GioMoCua.slice(0, 2)) + i).padStart(2, "0")}:00`,
      )
    : [];
  const bang = useMemo(() => {
    const m = new Map();
    for (const k of trong.dl?.[0] ?? []) (m.get(k.MaNV) ?? m.set(k.MaNV, new Set()).get(k.MaNV)).add(k.Gio);
    // PT kín lịch cả ngày không có dòng trống nào nên lấy thêm từ danh sách nhân viên của chi nhánh.
    for (const n of nv.dl?.[0] ?? []) if (n.MaCNHienTai === MaCN && !m.has(n.MaNV)) m.set(n.MaNV, new Set());
    const ten = new Map((nv.dl?.[0] ?? []).map((n) => [n.MaNV, n.HoTen]));
    return [...m]
      .map(([id, g]) => ({ id, ten: ten.get(id) ?? `PT ${id}`, g }))
      .filter((x) => (x.ten + x.id).toLowerCase().includes(loc.toLowerCase()))
      .sort((a, b) => a.id - b.id);
  }, [trong.dl, nv.dl, MaCN, loc]);
  const moi = () => {
    trong.taiLai();
    tang((n) => n + 1);
  };
  const dat = async () => {
    if (
      await goi(
        appointmentApi.createAppointment,
        { MaHV: hv.MaHV, MaNV: o.MaNV, MaCN, Ngay, Gio: o.Gio },
        `Đã đặt ${o.ten} lúc ${o.Gio} ngày ${ngay(Ngay)}.`,
      )
    )
      datO(null);
    moi();
  };
  const tranh = async () => {
    const kq = await Promise.allSettled(
      [hv, doiThu].map((h) =>
        appointmentApi.createAppointment({ MaHV: h.MaHV, MaNV: o.MaNV, MaCN, Ngay, Gio: o.Gio }),
      ),
    );
    [hv, doiThu].forEach((h, i) =>
      bao(
        kq[i].status === "fulfilled" ? `${h.HoTen}: đặt được.` : `${h.HoTen}: ${kq[i].reason.message}`,
        kq[i].status !== "fulfilled",
      ),
    );
    datO(null);
    moi();
  };
  return (
    <Page tieuDe="Lịch PT" moTa={`${thuTrongTuan(Ngay)}, ${ngay(Ngay)}`}>
      <div className="loc">
        <SelectField
          nhan="Chi nhánh"
          value={MaCN}
          onChange={(e) => {
            datCN(Number(e.target.value));
            datO(null);
          }}
          ds={p.chiNhanh.map((c) => [c.MaCN, c.TenCN])}
        />
        <Field
          nhan="Ngày tập"
          type="date"
          value={Ngay}
          min={homNay()}
          onChange={(e) => {
            if (e.target.value) {
              datNgay(e.target.value);
              datO(null);
            }
          }}
        />
        <button
          className="nut nhat"
          onClick={() => {
            datNgay(congNgay(Ngay, 1));
            datO(null);
          }}
        >
          Ngày tiếp theo
        </button>
        <Field nhan="Lọc PT" value={loc} onChange={(e) => datLoc(e.target.value)} placeholder="Tên hoặc mã" />
      </div>
      <div className="lich-khung">
        <div className="cuon lich-cuon">
          <QueryState t={trong}>
            {() => (
              <table className="lich">
                <thead>
                  <tr>
                    <th scope="col">PT</th>
                    {gio.map((g) => (
                      <th key={g} scope="col">
                        {g.slice(0, 2)}h
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {bang.map((x) => (
                    <tr key={x.id}>
                      <th scope="row">
                        {x.ten}
                        <small>{x.id}</small>
                      </th>
                      {gio.map((g) => {
                        const r = x.g.has(g);
                        const c = o?.MaNV === x.id && o.Gio === g;
                        return (
                          <td key={g}>
                            {r ? (
                              <button
                                className={c ? "khung-gio chon" : "khung-gio"}
                                aria-pressed={c}
                                aria-label={`${x.ten} lúc ${g}, còn trống`}
                                onClick={() => datO({ MaNV: x.id, Gio: g, ten: x.ten })}
                              />
                            ) : (
                              <span className="kin" role="img" aria-label="Đã kín hoặc đã qua" />
                            )}
                          </td>
                        );
                      })}
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </QueryState>
          {!trong.dang && !bang.length && <p className="trong">Không có PT nào khớp.</p>}
        </div>
        <aside className="phieu">
          <p className="chu-giai">
            <span>
              <i className="khung-gio" />
              Còn trống
            </span>
            <span>
              <i className="kin" />
              Đã kín
            </span>
          </p>
          {o ? (
            <p className="da-chon">
              {o.ten}
              <b>
                {o.Gio}, {ngay(Ngay)}
              </b>
            </p>
          ) : (
            <p className="trong">Chọn một ô trống trong lịch.</p>
          )}
          {!tuDat &&
            (hv ? (
              <div className="phieu-hv">
                <div>
                  <b>{hv.HoTen}</b>
                  <span>Mã {hv.MaHV}</span>
                </div>
                <button className="nut-chu" onClick={() => datHV(null)}>
                  Đổi
                </button>
              </div>
            ) : (
              <MemberSearch nhan="Đặt cho hội viên" nut="Chọn" xong={datHV} />
            ))}
          <button className="nut lon" disabled={!o || !hv || dang} onClick={dat}>
            Đặt buổi tập
          </button>
          {!tuDat && (
            <details>
              <summary>Thử hai người đặt cùng lúc</summary>
              <p>Gửi hai yêu cầu cùng một PT, cùng giờ trong cùng một lúc. Chỉ một người đặt được.</p>
              {doiThu ? (
                <div className="phieu-hv">
                  <div>
                    <b>{doiThu.HoTen}</b>
                    <span>Mã {doiThu.MaHV}</span>
                  </div>
                  <button className="nut-chu" onClick={() => datDoiThu(null)}>
                    Đổi
                  </button>
                </div>
              ) : (
                <MemberSearch nhan="Người thứ hai" nut="Chọn" xong={datDoiThu} />
              )}
              <button className="nut nhat" disabled={!o || !hv || !doiThu} onClick={tranh}>
                Gửi hai yêu cầu
              </button>
            </details>
          )}
        </aside>
      </div>
      {hv && (
        <section>
          <h2>{tuDat ? "Lịch của bạn" : `Lịch của ${hv.HoTen}`}</h2>
          <LichCuaHoiVien key={`${hv.MaHV}-${lan}`} MaHV={hv.MaHV} doi={trong.taiLai} />
        </section>
      )}
    </Page>
  );
}
