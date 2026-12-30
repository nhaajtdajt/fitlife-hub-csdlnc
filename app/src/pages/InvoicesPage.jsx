import { useState } from "react";
import { useSession } from "../context/session.js";
import { useQuery } from "../hooks/useQuery.js";
import { usePagedQuery } from "../hooks/usePagedQuery.js";
import { Pagination } from "../components/Pagination.jsx";
import { so, tien } from "../lib/format.js";
import { ngayGio, homNay } from "../lib/dates.js";
import { soTrong } from "../lib/forms.js";
import { Field, SelectField } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { Modal } from "../components/Modal.jsx";
import { Page, QueryState } from "../components/Page.jsx";
import { invoiceApi } from "../api/invoice.api.js";

function ChiTiet({ MaHD, dong }) {
  const t = useQuery(invoiceApi.getInvoices, { MaHD });
  return (
    <Modal tieuDe={`Hóa đơn ${MaHD}`} dong={dong}>
      <QueryState t={t}>
        {([[h], ds]) => (
          <>
            <p>
              {ngayGio(h.NgayLap)}, hội viên {h.MaHV}, nhân viên {h.MaNV}, {h.HinhThucThanhToan.toLowerCase()}
            </p>
            <Table
              dong={ds}
              khoa={(d) => d.MaHM}
              cot={[
                { ten: "Hàng mục", o: (d) => d.TenSanPham },
                { ten: "SL", phai: true, o: (d) => so(d.SoLuong) },
                { ten: "Đơn giá", phai: true, o: (d) => tien(d.DonGia) },
                { ten: "Thành tiền", phai: true, o: (d) => tien(d.ThanhTien) },
              ]}
            />
            <p className="tong">
              <span>Giảm giá {tien(h.GiamGia)}. Thực thu</span>
              <b>{tien(h.TongTien)}</b>
            </p>
          </>
        )}
      </QueryState>
    </Modal>
  );
}
export default function InvoicesPage() {
  const { MaCN, toanHe, chiNhanh } = useSession();
  const [loc, dat] = useState({ MaCN: toanHe ? null : MaCN, Tu: homNay(-1), Den: homNay() });
  const [xem, datXem] = useState(null);
  const t = usePagedQuery(invoiceApi.getInvoices, loc);
  const ten = (m) => chiNhanh.find((c) => c.MaCN === m)?.TenCN ?? m;
  return (
    <Page tieuDe="Hóa đơn" moTa="Hóa đơn đã thanh toán chỉ xem, không sửa hay xóa được.">
      <form
        className="loc"
        onSubmit={(e) => {
          e.preventDefault();
          const f = new FormData(e.target);
          const MaHD = soTrong(f, "MaHD");
          dat(
            MaHD
              ? { MaHD }
              : {
                  MaNV: soTrong(f, "MaNV"),
                  HinhThuc: f.get("HinhThuc") || null,
                  MaHV: soTrong(f, "MaHV"),
                  MaCN: soTrong(f, "MaCN"),
                  Tu: f.get("Tu") || null,
                  Den: f.get("Den") || null,
                },
          );
        }}
      >
        <Field nhan="Mã hóa đơn" name="MaHD" type="number" min={1} placeholder="Tra riêng theo mã" />
        <Field nhan="Mã hội viên" name="MaHV" type="number" min={1} />
        <Field nhan="Mã nhân viên" name="MaNV" type="number" min={1} />
        <SelectField
          nhan="Hình thức thanh toán"
          name="HinhThuc"
          ds={[["", "Tất cả"], ...["Tiền mặt", "VNPay", "Thẻ"].map((v) => [v, v])]}
        />
        <SelectField
          nhan="Chi nhánh"
          name="MaCN"
          defaultValue={loc.MaCN ?? ""}
          ds={[["", "Tất cả"], ...chiNhanh.map((c) => [c.MaCN, c.TenCN])]}
        />
        <Field nhan="Từ ngày" name="Tu" type="date" defaultValue={loc.Tu} />
        <Field nhan="Đến ngày" name="Den" type="date" defaultValue={loc.Den} />
        <button className="nut">Lọc hóa đơn</button>
      </form>
      <QueryState t={t}>
        {([ds]) => (
          <>
            <Table
              dong={ds}
              khoa={(h) => h.MaHD}
              chon={(h) => datXem(h.MaHD)}
              trong="Không có hóa đơn nào khớp bộ lọc."
              cot={[
                { ten: "Hóa đơn", o: (h) => h.MaHD },
                { ten: "Lúc", o: (h) => ngayGio(h.NgayLap) },
                { ten: "Nhân viên", o: (h) => h.MaNV },
                { ten: "Hội viên", o: (h) => h.MaHV },
                { ten: "Chi nhánh", o: (h) => ten(h.MaCN) },
                { ten: "Hình thức", o: (h) => h.HinhThucThanhToan },
                { ten: "Giảm giá", phai: true, o: (h) => tien(h.GiamGia) },
                { ten: "Thực thu", phai: true, o: (h) => tien(h.TongTien) },
              ]}
            />
            <Pagination t={t} nhan="Danh sách hóa đơn" />
          </>
        )}
      </QueryState>
      {xem && <ChiTiet MaHD={xem} dong={() => datXem(null)} />}
    </Page>
  );
}
