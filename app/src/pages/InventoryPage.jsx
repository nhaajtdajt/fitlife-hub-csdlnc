import { useState } from "react";
import { useSession } from "../context/session.js";
import { useQuery } from "../hooks/useQuery.js";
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
  const t = useQuery(productApi.getCatalog);
  const [goi, dang] = useAction();
  const [sua, datSua] = useState(null);
  const [loc, datLoc] = useState("");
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
      <QueryState t={t}>
        {([dm, kho]) => {
          const ton = kho
            .filter((k) => k.MaCN === MaCN)
            .map((k) => ({ ...k, Gia: dm.find((d) => d.MaHM === k.MaHM)?.Gia }))
            .filter((k) => k.TenSanPham.toLowerCase().includes(loc.toLowerCase()))
            .sort((a, b) => a.SoLuongTon - b.SoLuongTon);
          const co = new Set(kho.filter((k) => k.MaCN === MaCN).map((k) => k.MaHM));
          const chua = dm.filter((d) => d.LoaiHangMuc === "Sản phẩm" && d.DangKinhDoanh && !co.has(d.MaHM));
          return (
            <>
              <div className="loc">
                <Field nhan="Lọc sản phẩm" value={loc} onChange={(e) => datLoc(e.target.value)} />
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
                    <Field nhan="Số lượng kiểm kê" name="sl" type="number" min={0} defaultValue={0} required />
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
