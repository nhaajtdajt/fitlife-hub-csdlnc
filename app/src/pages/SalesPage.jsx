import { useMemo, useRef, useState } from "react";
import { useSearchParams } from "react-router-dom";
import { Minus, Plus, Trash2 } from "lucide-react";
import { useSession } from "../context/session.js";
import { useToast } from "../context/ToastContext.jsx";
import { useQuery } from "../hooks/useQuery.js";
import { useAction } from "../hooks/useAction.js";
import { so, tien } from "../lib/format.js";
import { ngay } from "../lib/dates.js";
import { Field, SelectField } from "../components/Fields.jsx";
import { MemberSearch } from "../components/MemberSearch.jsx";
import { TypeBadge, TierBadge } from "../components/Badges.jsx";
import { SpendingProgress } from "../components/SpendingProgress.jsx";
import { Page, Tabs, QueryState } from "../components/Page.jsx";
import { invoiceApi } from "../api/invoice.api.js";
import { memberApi } from "../api/member.api.js";
import { productApi } from "../api/product.api.js";

export default function SalesPage() {
  const { MaNV, MaCN } = useSession();
  const [sp] = useSearchParams();
  const dm = useQuery(productApi.getCatalog);
  const [hv, datHV] = useState(null);
  const [loai, datLoai] = useState("Gym");
  const [loc, datLoc] = useState("");
  const [gio, datGio] = useState([]);
  const [giam, datGiam] = useState(0);
  const [ht, datHT] = useState("Tiền mặt");
  const [kq, datKQ] = useState(null);
  const [goi, dang] = useAction();
  const bao = useToast();
  // Bấm lại sau khi rớt mạng phải gửi đúng mã cũ để không bán hai lần; đổi giỏ hàng mới sinh mã mới.
  const yc = useRef({ khoa: null, ma: null });

  const ton = useMemo(
    () => new Map((dm.dl?.[1] ?? []).filter((k) => k.MaCN === MaCN).map((k) => [k.MaHM, k.SoLuongTon])),
    [dm.dl, MaCN],
  );
  const hang = (dm.dl?.[0] ?? []).filter(
    (h) =>
      h.DangKinhDoanh &&
      h.LoaiHangMuc === loai &&
      (loai !== "Sản phẩm" || (ton.has(h.MaHM) && h.TenSanPham.toLowerCase().includes(loc.toLowerCase()))),
  );
  const tam = gio.reduce((t, g) => t + g.Gia * g.sl, 0);
  const doi = (h, them) =>
    datGio((g) => {
      const cu = g.find((x) => x.MaHM === h.MaHM);
      const sl = (cu?.sl ?? 0) + them;
      return sl <= 0
        ? g.filter((x) => x !== cu)
        : cu
          ? g.map((x) => (x === cu ? { ...x, sl } : x))
          : [...g, { ...h, sl }];
    });
  const trung = hv
    ? gio
        .filter((g) => ["Gym", "Yoga"].includes(g.LoaiHangMuc))
        .map((g) => hv.goi.find((x) => x.LoaiHangMuc === g.LoaiHangMuc))
        .filter(Boolean)
    : [];

  const thu = async () => {
    const don = {
      MaNV,
      MaHV: hv.MaHV,
      GiamGia: giam,
      HinhThuc: ht,
      Gio: gio.map((g) => ({ MaHM: g.MaHM, SoLuong: g.sl, DonGia: g.Gia })),
    };
    const khoa = JSON.stringify(don);
    if (yc.current.khoa !== khoa) yc.current = { khoa, ma: crypto.randomUUID() };
    const r = await goi(invoiceApi.checkout, { MaYeuCau: yc.current.ma, ...don });
    if (!r) return dm.taiLai();
    yc.current = { khoa: null, ma: null };
    const sau = await goi(memberApi.getMember, { MaHV: hv.MaHV });
    dm.taiLai();
    if (!sau) return bao(`Đã thu tiền, hóa đơn ${r[0][0].MaHD}. Tải lại trang để xem gói mới.`);
    const cu = new Set(hv.goi.map((g) => g.MaGHV));
    datKQ({
      MaHD: r[0][0].MaHD,
      truoc: hv,
      sau: sau[0][0],
      moi: sau[1].filter((g) => !cu.has(g.MaGHV)),
      thu: tam - giam,
      gio,
    });
    datHV({ ...sau[0][0], goi: sau[1] });
    datGio([]);
    datGiam(0);
  };

  if (kq)
    return (
      <Page
        tieuDe={`Đã thu ${tien(kq.thu)}`}
        moTa={`Hóa đơn ${kq.MaHD}, hội viên ${kq.sau.HoTen}`}
        phai={
          <button
            className="nut"
            onClick={() => {
              datKQ(null);
              datHV(null);
            }}
          >
            Bán đơn tiếp theo
          </button>
        }
      >
        <div className="hai-cot">
          <section>
            <h2>{kq.sau.Hang !== kq.truoc.Hang ? `Lên hạng ${kq.sau.Hang}` : `Hạng ${kq.sau.Hang}`}</h2>
            <p>
              Chi tiêu trong năm từ {tien(kq.truoc.TongChiTieu)} lên <b>{tien(kq.sau.TongChiTieu)}</b>. Cộng{" "}
              <b>{so(kq.sau.DiemTichLuy - kq.truoc.DiemTichLuy)} điểm</b>, tổng {so(kq.sau.DiemTichLuy)} điểm.
            </p>
            <SpendingProgress chiTieu={kq.sau.TongChiTieu} hang={kq.sau.Hang} />
          </section>
          <section>
            <h2>{kq.moi.length ? `${kq.moi.length} gói vừa tạo` : "Đơn này không có gói tập"}</h2>
            <ul className="goi-moi">
              {kq.moi.map((g) => (
                <li key={g.MaGHV}>
                  <TypeBadge loai={g.LoaiHangMuc} />
                  <b>{g.TenSanPham}</b>
                  <span>
                    Mã {g.MaGHV}, dùng đến {ngay(g.NgayHetHan)}
                    {g.SoBuoiConLai != null && `, ${g.SoBuoiConLai} buổi`}
                  </span>
                </li>
              ))}
            </ul>
          </section>
        </div>
      </Page>
    );
  return (
    <Page tieuDe="Bán hàng">
      <div className="ban">
        <section>
          <Tabs
            chon={loai}
            dat={datLoai}
            ds={["Gym", "Yoga", "PT", "Spa", "Vé lượt", "Sản phẩm"].map((x) => [x, x])}
          />
          {loai === "Sản phẩm" && (
            <div className="loc">
              <Field
                nhan="Lọc sản phẩm"
                value={loc}
                onChange={(e) => datLoc(e.target.value)}
                placeholder="Ví dụ: whey, thảm"
              />
            </div>
          )}
          <QueryState t={dm}>
            {() => (
              <ul className="mat-hang">
                {hang.map((h) => {
                  const con = ton.get(h.MaHM);
                  const het = loai === "Sản phẩm" && !con;
                  return (
                    <li key={h.MaHM}>
                      <button onClick={() => doi(h, 1)} disabled={het}>
                        <span>{h.TenSanPham}</span>
                        <b>{tien(h.Gia)}</b>
                        {loai === "Sản phẩm" && <small>{het ? "Hết hàng" : `Còn ${con}`}</small>}
                      </button>
                    </li>
                  );
                })}
                {!hang.length && <li className="trong">Không có mặt hàng nào khớp.</li>}
              </ul>
            )}
          </QueryState>
        </section>
        <aside className="phieu" aria-label="Đơn hàng">
          {hv ? (
            <div className="phieu-hv">
              <div>
                <b>{hv.HoTen}</b>
                <span>
                  Mã {hv.MaHV}, {hv.SDT}
                </span>
              </div>
              <TierBadge hang={hv.Hang} />
              <button className="nut-chu" onClick={() => datHV(null)}>
                Đổi
              </button>
            </div>
          ) : (
            <MemberSearch nhan="Bán cho hội viên" nut="Chọn" tuDong={sp.get("hv")} xong={datHV} />
          )}
          <ul className="gio">
            {gio.map((g) => (
              <li key={g.MaHM}>
                <div>
                  <b>{g.TenSanPham}</b>
                  <span>{tien(g.Gia)}</span>
                </div>
                <div className="sl">
                  <button className="tron" aria-label={`Bớt ${g.TenSanPham}`} onClick={() => doi(g, -1)}>
                    {g.sl === 1 ? <Trash2 size={16} /> : <Minus size={16} />}
                  </button>
                  <output>{g.sl}</output>
                  <button className="tron" aria-label={`Thêm ${g.TenSanPham}`} onClick={() => doi(g, 1)}>
                    <Plus size={16} />
                  </button>
                </div>
                <b className="tt-dong">{tien(g.Gia * g.sl)}</b>
              </li>
            ))}
            {!gio.length && <li className="trong">Chọn gói hoặc sản phẩm bên trái.</li>}
          </ul>
          {trung.map((g) => (
            <p key={g.MaGHV} className="nhac">
              Đang có {g.TenSanPham} đến {ngay(g.NgayHetHan)}. Gói mới bắt đầu ngay hôm nay, phần ngày trùng không
              được bù.
            </p>
          ))}
          <Field
            nhan="Giảm giá (đồng)"
            type="number"
            min={0}
            max={tam}
            step={1000}
            value={giam}
            onChange={(e) => datGiam(Math.max(0, Math.trunc(Number(e.target.value) || 0)))}
          />
          <SelectField
            nhan="Hình thức thanh toán"
            value={ht}
            onChange={(e) => datHT(e.target.value)}
            ds={["Tiền mặt", "VNPay", "Thẻ"].map((x) => [x, x])}
          />
          <p className="tong">
            <span>Phải thu</span>
            <b>{tien(Math.max(0, tam - giam))}</b>
          </p>
          <button className="nut lon" disabled={!hv || !gio.length || dang || giam > tam} onClick={thu}>
            {dang ? "Đang thu tiền…" : "Thu tiền và tạo gói"}
          </button>
        </aside>
      </div>
    </Page>
  );
}
