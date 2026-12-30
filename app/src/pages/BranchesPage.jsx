import { useState } from "react";
import { useSession } from "../context/session.js";
import { useQuery } from "../hooks/useQuery.js";
import { useAction } from "../hooks/useAction.js";
import { so, tien } from "../lib/format.js";
import { ngay } from "../lib/dates.js";
import { Field } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { Modal } from "../components/Modal.jsx";
import { Page, QueryState } from "../components/Page.jsx";
import { branchApi } from "../api/branch.api.js";
import { commissionApi } from "../api/commission.api.js";

function Muc({ MaCN, xong }) {
  const t = useQuery(commissionApi.getCommissionRates, { MaCN });
  const [goi, dang] = useAction();
  return (
    <section>
      <h3>Hoa hồng PT mỗi buổi</h3>
      <QueryState t={t}>
        {([ds]) => (
          <Table
            dong={ds}
            khoa={(d) => d.NgayBatDau}
            trong="Chưa có mức nào."
            cot={[
              { ten: "Từ ngày", o: (d) => ngay(d.NgayBatDau) },
              { ten: "Đến ngày", o: (d) => ngay(d.NgayKetThuc) || "Chưa kết thúc" },
              { ten: "Mỗi buổi", phai: true, o: (d) => tien(d.MucHoaHongMoiBuoi) },
            ]}
          />
        )}
      </QueryState>
      <form
        className="loc"
        onSubmit={async (e) => {
          e.preventDefault();
          if (
            await goi(
              commissionApi.setCommissionRate,
              { MaCN, Muc: Number(new FormData(e.target).get("muc")) },
              (k) => `Mức mới có hiệu lực từ ${ngay(k[0][0].NgayHieuLuc)}.`,
            )
          ) {
            t.taiLai();
            xong();
          }
        }}
      >
        <Field nhan="Mức mới (đồng)" name="muc" type="number" min={0} step={1000} required />
        <button className="nut nhat" disabled={dang}>
          Áp dụng từ ngày mai
        </button>
      </form>
    </section>
  );
}
export default function BranchesPage() {
  const { chiNhanh, taiCN } = useSession();
  const [sua, dat] = useState(null);
  const [goi, dang] = useAction();
  return (
    <Page
      tieuDe="Chi nhánh"
      phai={
        <button className="nut" onClick={() => dat({})}>
          Thêm chi nhánh
        </button>
      }
    >
      <Table
        dong={chiNhanh}
        khoa={(c) => c.MaCN}
        chon={dat}
        cot={[
          { ten: "Chi nhánh", o: (c) => c.TenCN },
          { ten: "Địa chỉ", o: (c) => c.DiaChi },
          { ten: "Điện thoại", o: (c) => c.SDT },
          { ten: "Mở cửa", o: (c) => `${c.GioMoCua} đến ${c.GioDongCua}` },
          { ten: "Sức chứa", phai: true, o: (c) => so(c.SucChua) },
          { ten: "Hoa hồng mỗi buổi", phai: true, o: (c) => tien(c.MucHoaHongMoiBuoi) || "Chưa đặt" },
        ]}
      />
      {sua && (
        <Modal tieuDe={sua.TenCN ?? "Chi nhánh mới"} dong={() => dat(null)}>
          <form
            className="mau"
            onSubmit={async (e) => {
              e.preventDefault();
              const f = new FormData(e.target);
              if (
                await goi(
                  sua.MaCN ? branchApi.replaceBranch : branchApi.createBranch,
                  {
                    MaCN: sua.MaCN,
                    TenCN: f.get("Ten").trim(),
                    DiaChi: f.get("DiaChi").trim(),
                    SDT: f.get("SDT"),
                    GioMoCua: f.get("Mo"),
                    GioDongCua: f.get("Dong"),
                    SucChua: Number(f.get("SucChua")),
                  },
                  "Đã lưu chi nhánh.",
                )
              ) {
                dat(null);
                taiCN();
              }
            }}
          >
            <Field nhan="Tên" name="Ten" defaultValue={sua.TenCN} required maxLength={100} />
            <Field nhan="Địa chỉ" name="DiaChi" defaultValue={sua.DiaChi} required maxLength={255} />
            <Field
              nhan="Điện thoại"
              name="SDT"
              defaultValue={sua.SDT}
              required
              pattern="[0-9]{10}"
              title="10 chữ số"
            />
            <Field nhan="Sức chứa" name="SucChua" type="number" min={1} defaultValue={sua.SucChua} required />
            <Field nhan="Giờ mở cửa" name="Mo" type="time" defaultValue={sua.GioMoCua ?? "06:00"} required />
            <Field nhan="Giờ đóng cửa" name="Dong" type="time" defaultValue={sua.GioDongCua ?? "22:00"} required />
            <button className="nut" disabled={dang}>
              Lưu chi nhánh
            </button>
          </form>
          {sua.MaCN && <Muc MaCN={sua.MaCN} xong={taiCN} />}
        </Modal>
      )}
    </Page>
  );
}
