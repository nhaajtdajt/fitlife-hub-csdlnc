import { useState } from "react";
import { useSession } from "../context/session.js";
import { useQuery } from "../hooks/useQuery.js";
import { usePagedQuery } from "../hooks/usePagedQuery.js";
import { Pagination, SearchField } from "../components/Pagination.jsx";
import { useAction } from "../hooks/useAction.js";
import { tien } from "../lib/format.js";
import { ngay, homNay } from "../lib/dates.js";
import { Field, SelectField } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { Modal } from "../components/Modal.jsx";
import { Page, QueryState } from "../components/Page.jsx";
import { employeeApi } from "../api/employee.api.js";

const chucVu = ["PT", "Lễ tân", "Nhân viên bán hàng", "Quản lý chi nhánh"];

function HoSo({ MaNV, dong, doi }) {
  const { chiNhanh, toanHe } = useSession();
  const t = useQuery(employeeApi.getEmployeeProfile, { MaNV });
  const [goi, dang] = useAction();
  const [hoi, datHoi] = useState(false);
  const xong = (k) => {
    if (k) {
      t.taiLai();
      doi();
    }
  };
  return (
    <aside className="phieu ho-so">
      <QueryState t={t}>
        {([[n], ls, vuong]) => {
          const lam = n.MaCNHienTai != null;
          return (
            <>
              <header>
                <div>
                  <h2>{n.HoTen}</h2>
                  <p>
                    {n.ChucVu}, mã {n.MaNV}
                  </p>
                </div>
                <button className="nut-chu" onClick={dong}>
                  Đóng
                </button>
              </header>
              <h3>Lịch sử công tác</h3>
              <ol className="cong-tac">
                {ls.map((l) => {
                  const cho = l.NgayBatDau > homNay();
                  const nay = !cho && (!l.NgayKetThuc || l.NgayKetThuc >= homNay());
                  return (
                    <li key={l.MaLSCT} className={cho ? "cho" : nay ? "nay" : ""}>
                      <b>{l.TenCN}</b>
                      <span>
                        {ngay(l.NgayBatDau)} đến {l.NgayKetThuc ? ngay(l.NgayKetThuc) : "nay"}
                        {cho && ", chờ hiệu lực"}
                      </span>
                    </li>
                  );
                })}
              </ol>
              {vuong.length > 0 && (
                <>
                  <h3>{vuong.length} lịch PT đã đặt từ ngày mai</h3>
                  <p className="nhac">
                    Còn các lịch này thì chưa điều chuyển hoặc cho nghỉ được:{" "}
                    {vuong
                      .slice(0, 6)
                      .map((v) => `${v.ThoiGianBatDau} ${ngay(v.NgayTap)}`)
                      .join("; ")}
                    {vuong.length > 6 && "…"}
                  </p>
                </>
              )}
              {lam && toanHe && (
                <>
                  <form
                    className="mau"
                    onSubmit={async (e) => {
                      e.preventDefault();
                      xong(
                        await goi(
                          employeeApi.transferTrainer,
                          { MaNV, MaCNDich: Number(new FormData(e.target).get("cn")) },
                          (k) => `Đã điều chuyển, hiệu lực từ ${ngay(k[0][0].NgayHieuLuc)}.`,
                        ),
                      );
                    }}
                  >
                    <h3>Điều chuyển</h3>
                    <SelectField
                      nhan="Đến chi nhánh"
                      name="cn"
                      ds={chiNhanh.filter((c) => c.MaCN !== n.MaCNHienTai).map((c) => [c.MaCN, c.TenCN])}
                    />
                    <button className="nut" disabled={dang}>
                      Điều chuyển từ ngày mai
                    </button>
                  </form>
                  <form
                    key={n.HoTen + n.SDT + n.LuongCoBan}
                    className="mau"
                    onSubmit={async (e) => {
                      e.preventDefault();
                      const f = new FormData(e.target);
                      xong(
                        await goi(
                          employeeApi.updateEmployee,
                          {
                            MaNV,
                            HoTen: f.get("HoTen").trim(),
                            SDT: f.get("SDT"),
                            LuongCoBan: Number(f.get("Luong")),
                          },
                          "Đã lưu hồ sơ.",
                        ),
                      );
                    }}
                  >
                    <h3>Thông tin và lương</h3>
                    <Field nhan="Họ tên" name="HoTen" defaultValue={n.HoTen} required maxLength={100} />
                    <Field
                      nhan="Số điện thoại"
                      name="SDT"
                      defaultValue={n.SDT}
                      required
                      pattern="[0-9]{10}"
                      title="10 chữ số"
                    />
                    <Field
                      nhan="Lương cơ bản (đồng)"
                      name="Luong"
                      type="number"
                      min={0}
                      step={1}
                      defaultValue={n.LuongCoBan}
                      required
                    />
                    <button className="nut nhat" disabled={dang}>
                      Lưu hồ sơ
                    </button>
                  </form>
                  {hoi ? (
                    <div className="nhac">
                      <p>{n.HoTen} làm hết hôm nay và nghỉ từ ngày mai?</p>
                      <div className="hang-nut">
                        <button
                          className="nut nguy"
                          disabled={dang}
                          onClick={async () => {
                            xong(
                              await goi(
                                employeeApi.terminateEmployment,
                                { MaNV },
                                "Đã ghi nhận nghỉ việc từ ngày mai.",
                              ),
                            );
                            datHoi(false);
                          }}
                        >
                          Cho nghỉ việc
                        </button>
                        <button className="nut nhat" onClick={() => datHoi(false)}>
                          Giữ lại
                        </button>
                      </div>
                    </div>
                  ) : (
                    <button className="nut-chu nguy" onClick={() => datHoi(true)}>
                      Cho nghỉ việc
                    </button>
                  )}
                </>
              )}
              {!lam && <p className="trong">Nhân viên này đã nghỉ việc.</p>}
            </>
          );
        }}
      </QueryState>
    </aside>
  );
}

export default function EmployeesPage() {
  const { MaCN, toanHe, chiNhanh } = useSession();
  const [loc, dat] = useState({ MaCN: toanHe ? null : MaCN, ChucVu: null, GomDaNghi: false });
  const [xem, datXem] = useState(null);
  const [moi, datMoi] = useState(false);
  const [goi, dang] = useAction();
  const t = usePagedQuery(employeeApi.listEmployees, loc);
  return (
    <Page
      tieuDe="Nhân sự"
      phai={
        toanHe && (
          <button className="nut" onClick={() => datMoi(true)}>
            Tiếp nhận nhân viên
          </button>
        )
      }
    >
      <div className="loc">
        {toanHe && (
          <SelectField
            nhan="Chi nhánh"
            value={loc.MaCN ?? ""}
            onChange={(e) => dat({ ...loc, MaCN: Number(e.target.value) || null })}
            ds={[["", "Tất cả"], ...chiNhanh.map((c) => [c.MaCN, c.TenCN])]}
          />
        )}
        <SelectField
          nhan="Chức vụ"
          value={loc.ChucVu ?? ""}
          onChange={(e) => dat({ ...loc, ChucVu: e.target.value || null })}
          ds={[["", "Tất cả"], ...chucVu.map((c) => [c, c])]}
        />
        <SearchField t={t} />
        {toanHe && !loc.MaCN && (
          <label className="hop-chon">
            <input
              type="checkbox"
              checked={loc.GomDaNghi}
              onChange={(e) => dat({ ...loc, GomDaNghi: e.target.checked })}
            />{" "}
            Gồm người đã nghỉ
          </label>
        )}
      </div>
      <div className={xem ? "chia" : ""}>
        <QueryState t={t}>
          {([ds]) => (
            <>
              <Table
                dong={ds}
                khoa={(n) => n.MaNV}
                dangChon={xem}
                chon={(n) => datXem(n.MaNV)}
                trong="Không có nhân viên nào khớp."
                cot={[
                  { ten: "Họ tên", o: (n) => n.HoTen },
                  { ten: "Mã", phai: true, o: (n) => n.MaNV },
                  { ten: "Chức vụ", o: (n) => n.ChucVu },
                  { ten: "Chi nhánh", o: (n) => n.TenCN ?? <span className="mo">Đã nghỉ</span> },
                  ...(xem
                    ? []
                    : [
                        { ten: "Điện thoại", o: (n) => n.SDT },
                        { ten: "Lương cơ bản", phai: true, o: (n) => tien(n.LuongCoBan) },
                      ]),
                ]}
              />
              <Pagination t={t} nhan="Danh sách nhân viên" />
            </>
          )}
        </QueryState>
        {xem && <HoSo key={xem} MaNV={xem} dong={() => datXem(null)} doi={t.taiLai} />}
      </div>
      {moi && (
        <Modal tieuDe="Tiếp nhận nhân viên" dong={() => datMoi(false)}>
          <form
            className="mau"
            onSubmit={async (e) => {
              e.preventDefault();
              const f = new FormData(e.target);
              const k = await goi(
                employeeApi.hireEmployee,
                {
                  HoTen: f.get("HoTen").trim(),
                  SDT: f.get("SDT"),
                  ChucVu: f.get("ChucVu"),
                  LuongCoBan: Number(f.get("Luong")),
                  MaCN: Number(f.get("cn")),
                },
                (r) => `Đã tiếp nhận, mã nhân viên ${r[0][0].MaNV}.`,
              );
              if (k) {
                datMoi(false);
                t.taiLai();
                datXem(k[0][0].MaNV);
              }
            }}
          >
            <Field nhan="Họ tên" name="HoTen" required maxLength={100} />
            <Field nhan="Số điện thoại" name="SDT" required pattern="[0-9]{10}" title="10 chữ số" />
            <SelectField nhan="Chức vụ" name="ChucVu" ds={chucVu.map((c) => [c, c])} />
            <SelectField nhan="Chi nhánh" name="cn" ds={chiNhanh.map((c) => [c.MaCN, c.TenCN])} />
            <Field
              nhan="Lương cơ bản (đồng)"
              name="Luong"
              type="number"
              min={0}
              step={1}
              required
              goiY="Chức vụ không đổi được sau khi tiếp nhận."
            />
            <button className="nut" disabled={dang}>
              Tiếp nhận từ hôm nay
            </button>
          </form>
        </Modal>
      )}
    </Page>
  );
}
