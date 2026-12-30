import { useState } from "react";
import { useSession } from "../context/session.js";
import { usePagedQuery } from "../hooks/usePagedQuery.js";
import { Pagination, SearchField } from "../components/Pagination.jsx";
import { useAction } from "../hooks/useAction.js";
import { so, tien } from "../lib/format.js";
import { Field, SelectField } from "../components/Fields.jsx";
import { Table } from "../components/Table.jsx";
import { Modal } from "../components/Modal.jsx";
import { Page, QueryState } from "../components/Page.jsx";
import { inventoryApi } from "../api/inventory.api.js";
import { productApi } from "../api/product.api.js";

export default function InventoryPage() {
  const { MaCN, cn } = useSession();
  const [stock, setStock] = useState("");
  const t = usePagedQuery(productApi.getCatalog, { MaCN, HetHang: stock || null });
  const [goi, dang] = useAction();
  const [sua, datSua] = useState(null);
  const lam = async (MaHM, TacVu, Luong, xong) => {
    const ketQua =
      TacVu === "open"
        ? await goi(inventoryApi.openStock, { MaCN, MaHM, Luong }, xong)
        : TacVu === "close"
          ? await goi(inventoryApi.closeStock, { MaCN, MaHM }, xong)
          : await goi(inventoryApi.adjustStock, { MaCN, MaHM, Luong }, xong);
    if (ketQua) {
      datSua(null);
      t.taiLai();
    }
  };
  return (
    <Page tieuDe="Kho hàng" moTa={cn?.TenCN}>
      <div className="loc">
        <SearchField t={t} nhan="Tên hoặc mã sản phẩm" />
        <SelectField
          nhan="Tồn kho"
          value={stock}
          onChange={(e) => setStock(e.target.value)}
          ds={[
            ["", "Tất cả"],
            ["false", "Còn hàng"],
            ["true", "Hết hàng"],
          ]}
        />
      </div>
      <QueryState t={t}>
        {([ton, , chua]) => {
          return (
            <>
              <div className="loc">
                {chua.length > 0 && (
                  <form
                    className="loc"
                    onSubmit={(e) => {
                      e.preventDefault();
                      const f = new FormData(e.target);
                      lam(Number(f.get("hm")), "open", Number(f.get("sl")), "Đã mở bán tại chi nhánh.");
                    }}
                  >
                    <SelectField nhan="Mở bán thêm" name="hm" ds={chua.map((d) => [d.MaHM, d.TenSanPham])} />
                    <Field
                      nhan="Số lượng kiểm kê"
                      name="sl"
                      type="number"
                      min={0}
                      defaultValue={0}
                      required
                    />
                    <button className="nut nhat" disabled={dang}>
                      Mở bán
                    </button>
                  </form>
                )}
              </div>
              <Table
                dong={ton}
                khoa={(k) => k.MaHM}
                trong="Không có sản phẩm nào khớp."
                cot={[
                  { ten: "Sản phẩm", o: (k) => k.TenSanPham },
                  { ten: "Giá bán", phai: true, o: (k) => tien(k.Gia) },
                  {
                    ten: "Tồn",
                    phai: true,
                    o: (k) => (k.SoLuongTon === 0 ? <b className="het">Hết hàng</b> : so(k.SoLuongTon)),
                  },
                  {
                    ten: "",
                    phai: true,
                    o: (k) => (
                      <span className="hang-nut phai">
                        <button className="nut-chu" onClick={() => datSua(k)}>
                          Nhập hoặc điều chỉnh
                        </button>
                        {k.SoLuongTon === 0 && (
                          <button
                            className="nut-chu"
                            disabled={dang}
                            onClick={() => lam(k.MaHM, "close", 0, "Đã ngừng bán tại chi nhánh.")}
                          >
                            Ngừng bán
                          </button>
                        )}
                      </span>
                    ),
                  },
                ]}
              />
              <Pagination t={t} nhan="Tồn kho chi nhánh" />
            </>
          );
        }}
      </QueryState>
      {sua && (
        <Modal tieuDe={sua.TenSanPham} dong={() => datSua(null)}>
          <form
            className="mau"
            onSubmit={(e) => {
              e.preventDefault();
              const n = Number(new FormData(e.target).get("sl"));
              lam(sua.MaHM, "adjust", n, `Tồn mới là ${so(sua.SoLuongTon + n)}.`);
            }}
          >
            <p>Đang tồn {so(sua.SoLuongTon)}.</p>
            <Field
              nhan="Số lượng thay đổi"
              name="sl"
              type="number"
              step={1}
              required
              autoFocus
              goiY="Số dương để nhập thêm, số âm để giảm khi kiểm kê thiếu."
            />
            <button className="nut" disabled={dang}>
              Lưu số tồn
            </button>
          </form>
        </Modal>
      )}
    </Page>
  );
}
