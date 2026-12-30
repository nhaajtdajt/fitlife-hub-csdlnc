import { useState } from "react";
import { useQuery } from "../hooks/useQuery.js";
import { usePagedQuery } from "../hooks/usePagedQuery.js";
import { Pagination, SearchField } from "../components/Pagination.jsx";
import { useAction } from "../hooks/useAction.js";
import { tien } from "../lib/format.js";
import { soTrong } from "../lib/forms.js";
import { Field, SelectField } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { TypeBadge } from "../components/Badges.jsx";
import { Modal } from "../components/Modal.jsx";
import { Page, Tabs, QueryState } from "../components/Page.jsx";
import { packageApi } from "../api/package.api.js";
import { productApi } from "../api/product.api.js";

export default function CatalogPage() {
  const [tab, datTab] = useState("goi");
  const g = useQuery(packageApi.listPackages, { ChiDangBan: false });
  const [sale, setSale] = useState("");
  const s = usePagedQuery(
    productApi.getCatalog,
    { Loai: "Sản phẩm", DangKinhDoanh: sale || null },
    tab === "sp",
  );
  const [hop, datHop] = useState(null);
  const [loai, datLoai] = useState("Gym");
  const [goi, dang] = useAction();
  const laSP = tab === "sp";
  const gui = async (e) => {
    e.preventDefault();
    const f = new FormData(e.target),
      Ten = f.get("Ten").trim(),
      Gia = Number(f.get("Gia")),
      ban = f.get("ban") !== "0";
    const kq = laSP
      ? await goi(
          hop.MaHM ? productApi.replaceProduct : productApi.createProduct,
          { MaHM: hop.MaHM, Ten, Gia, Ban: ban },
          "Đã lưu sản phẩm.",
        )
      : hop.MaHM
        ? await goi(packageApi.updatePackage, { MaHM: hop.MaHM, Ten, Gia, DangKinhDoanh: ban }, "Đã lưu gói.")
        : await goi(
            packageApi.createPackage,
            {
              Ten,
              Loai: loai,
              Gia,
              ThoiHanThang: soTrong(f, "thang"),
              SoBuoiBanDau: ["Spa", "Vé lượt"].includes(loai) ? 1 : soTrong(f, "buoi"),
            },
            "Đã thêm gói.",
          );
    if (kq) {
      datHop(null);
      (laSP ? s : g).taiLai();
    }
  };
  const cot = [
    { ten: "Tên", o: (d) => d.TenSanPham },
    { ten: "Loại", o: (d) => <TypeBadge loai={d.LoaiHangMuc} /> },
    ...(laSP
      ? []
      : [
          { ten: "Thời hạn", phai: true, o: (d) => (d.ThoiHanThang ? `${d.ThoiHanThang} tháng` : "7 ngày") },
          { ten: "Số buổi", phai: true, o: (d) => d.SoBuoiBanDau ?? "Không giới hạn" },
        ]),
    { ten: "Giá", phai: true, o: (d) => tien(d.Gia) },
    { ten: "Trạng thái", o: (d) => (d.DangKinhDoanh ? "Đang bán" : <span className="mo">Ngừng bán</span>) },
  ];
  return (
    <Page
      tieuDe="Gói và sản phẩm"
      moTa="Giá mới chỉ áp dụng cho hóa đơn sau này. Gói đã bán giữ nguyên quyền lợi."
      phai={
        <button className="nut" onClick={() => datHop({})}>
          {laSP ? "Thêm sản phẩm" : "Thêm gói"}
        </button>
      }
    >
      <Tabs
        chon={tab}
        dat={datTab}
        ds={[
          ["goi", "Gói dịch vụ"],
          ["sp", "Sản phẩm"],
        ]}
      />
      {laSP && (
        <div className="loc">
          <SearchField t={s} nhan="Tên hoặc mã sản phẩm" />
          <SelectField
            nhan="Trạng thái"
            value={sale}
            onChange={(e) => setSale(e.target.value)}
            ds={[
              ["", "Tất cả"],
              ["true", "Đang bán"],
              ["false", "Ngừng bán"],
            ]}
          />
        </div>
      )}
      <QueryState t={laSP ? s : g}>
        {([ds]) => (
          <>
            <Table dong={ds} khoa={(d) => d.MaHM} chon={datHop} cot={cot} />
            {laSP && <Pagination t={s} nhan="Sản phẩm" />}
          </>
        )}
      </QueryState>
      {hop && (
        <Modal tieuDe={hop.TenSanPham ?? (laSP ? "Sản phẩm mới" : "Gói mới")} dong={() => datHop(null)}>
          <form className="mau" onSubmit={gui}>
            <Field nhan="Tên" name="Ten" defaultValue={hop.TenSanPham} required maxLength={150} />
            <Field
              nhan="Giá (đồng)"
              name="Gia"
              type="number"
              min={1}
              step={1}
              defaultValue={hop.Gia}
              required
            />
            {!laSP && !hop.MaHM && (
              <>
                <SelectField
                  nhan="Loại"
                  value={loai}
                  onChange={(e) => datLoai(e.target.value)}
                  ds={["Gym", "Yoga", "PT", "Spa", "Vé lượt"].map((x) => [x, x])}
                />
                {["Gym", "Yoga", "PT"].includes(loai) && (
                  <SelectField
                    nhan="Thời hạn"
                    name="thang"
                    ds={(loai === "PT" ? [3, 6, 12] : [1, 3, 6, 12]).map((n) => [n, `${n} tháng`])}
                  />
                )}
                {loai === "PT" && <Field nhan="Số buổi" name="buoi" type="number" min={1} required />}
              </>
            )}
            {hop.MaHM && !laSP && <p>Muốn đổi thời hạn hoặc số buổi thì ngừng gói này và thêm gói mới.</p>}
            {(hop.MaHM || laSP) && (
              <SelectField
                nhan="Trạng thái"
                name="ban"
                defaultValue={hop.DangKinhDoanh === false ? "0" : "1"}
                ds={[
                  ["1", "Đang bán"],
                  ["0", "Ngừng bán"],
                ]}
              />
            )}
            <button className="nut" disabled={dang}>
              {hop.MaHM ? "Lưu" : "Thêm"}
            </button>
          </form>
        </Modal>
      )}
    </Page>
  );
}
