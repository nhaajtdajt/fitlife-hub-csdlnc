import React, { useEffect, useState } from "react";
import { createRoot } from "react-dom/client";
import {
  Activity,
  ShoppingBag,
  Boxes,
  ReceiptText,
  ChartColumn,
  Plus,
  Minus,
  BottleWine,
  Dumbbell,
  Ticket,
  Package,
  Printer,
} from "lucide-react";
import "./style.css";

const pages = ["Bán hàng", "Sản phẩm & kho", "Hóa đơn", "Báo cáo"];
const icons = [ShoppingBag, Boxes, ReceiptText, ChartColumn];
const money = (n) => Number(n).toLocaleString("vi-VN") + " ₫";
const today = new Date().toLocaleDateString("sv-SE");
const month = today.slice(0, 8) + "01";
async function api(path, body = {}) {
  const res = await fetch("/api/d/" + path, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  const result = await res.json();
  if (!res.ok) throw new Error(result.error);
  return result;
}
function Field({ label, name, value = "", type = "number", ...props }) {
  return (
    <label>
      {label}
      <input name={name} type={type} defaultValue={value} {...props} />
    </label>
  );
}
function Branch({ branches, all = false }) {
  return (
    <label>
      Chi nhánh
      <select name="branch">
        {all && <option value="">Toàn hệ thống</option>}
        {branches.map((b) => (
          <option key={b.MaCN} value={b.MaCN}>
            Chi nhánh {b.MaCN}
          </option>
        ))}
      </select>
    </label>
  );
}
function Table({ heads, rows }) {
  return (
    <div className="scroll">
      <table>
        <thead>
          <tr>
            {heads.map((h) => (
              <th key={h}>{h}</th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row, i) => (
            <tr key={i}>
              {row.map((cell, j) => (
                <td key={j}>{cell}</td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
      {!rows.length && <p>Chưa có dữ liệu</p>}
    </div>
  );
}
function Receipt({ data, close }) {
  const [[h], lines] = data;
  return (
    <dialog open aria-label="Biên nhận">
      <div className="row">
        <h2>Biên nhận #{h.MaHD}</h2>
        <button onClick={close}>Đóng</button>
      </div>
      <p>
        {h.NgayLap} · Chi nhánh {h.MaCN} · {h.HinhThucThanhToan}
      </p>
      <p>
        Hội viên #{h.MaHV} · Nhân viên #{h.MaNV}
      </p>
      <Table
        heads={["Hàng mục", "SL", "Đơn giá", "Thành tiền"]}
        rows={lines.map((l) => [
          l.TenSanPham,
          l.SoLuong,
          money(l.DonGia),
          money(l.ThanhTien),
        ])}
      />
      <p>Giảm giá {money(h.GiamGia)}</p>
      <h2>Đã thu {money(h.TongTien)}</h2>
      <button className="primary" onClick={() => window.print()}>
        <Printer size={16} /> In biên nhận
      </button>
    </dialog>
  );
}
function App() {
  const [page, setPage] = useState(0);
  const [[items, stock, branches], setData] = useState([[], [], []]);
  const [notice, setNotice] = useState("");
  const [busy, setBusy] = useState(false);
  const [receipt, setReceipt] = useState(null);
  async function run(action) {
    if (busy) return;
    setNotice("");
    setBusy(true);
    try {
      await action();
    } catch (e) {
      setNotice(e.message);
    } finally {
      setBusy(false);
    }
  }
  async function reload() {
    setData(await api("catalog"));
  }
  async function show(invoice) {
    setReceipt(await api("receipts", { invoice }));
  }
  useEffect(() => {
    run(reload);
  }, []);
  const Screen = [Sale, Inventory, History, Reports][page];
  return (
    <>
      <header>
        <strong>
          <Activity />
          FitLife Hub
        </strong>
        <nav>
          {pages.map((p, i) => {
            const Icon = icons[i];
            return (
              <button
                key={p}
                disabled={busy}
                className={i === page ? "selected" : ""}
                onClick={() => {
                  setPage(i);
                  setNotice("");
                }}
              >
                <Icon size={17} />
                {p}
              </button>
            );
          })}
        </nav>
      </header>
      <main>
        <div className="row">
          <h1>{pages[page]}</h1>
          <small>
            {busy ? "Đang xử lý…" : new Date().toLocaleDateString("vi-VN")}
          </small>
        </div>
        {notice && <p role="status">{notice}</p>}
        <fieldset disabled={busy || !!receipt}>
          <Screen
            {...{ items, stock, branches, run, reload, show, setNotice }}
          />
        </fieldset>
      </main>
      {receipt && (
        <div className="overlay">
          <Receipt data={receipt} close={() => setReceipt(null)} />
        </div>
      )}
    </>
  );
}
function Sale({ items, run, show, reload }) {
  const [cart, setCart] = useState([]);
  const [term, setTerm] = useState("");
  const [discount, setDiscount] = useState(0);
  const [key, setKey] = useState(crypto.randomUUID());
  function change(row, delta) {
    setKey(crypto.randomUUID());
    const found = cart.find((l) => l.MaHM === row.MaHM);
    setCart(
      found
        ? cart
            .map((l) =>
              l === found ? { ...l, SoLuong: l.SoLuong + delta } : l,
            )
            .filter((l) => l.SoLuong > 0)
        : [
            ...cart,
            {
              MaHM: row.MaHM,
              SoLuong: 1,
              DonGia: row.Gia,
              name: row.TenSanPham,
            },
          ],
    );
  }
  const total = cart.reduce((s, l) => s + l.SoLuong * l.DonGia, 0);
  function pay(e) {
    e.preventDefault();
    const data = new FormData(e.currentTarget);
    run(async () => {
      const [[bill]] = await api("checkout", {
        key,
        member: +data.get("member"),
        staff: +data.get("staff"),
        method: data.get("method"),
        discount,
        lines: cart,
      });
      setCart([]);
      setDiscount(0);
      setKey(crypto.randomUUID());
      await show(bill.MaHD);
      await reload();
    });
  }
  return (
    <div className="layout">
      <div>
        <input
          type="search"
          placeholder="Tìm sản phẩm hoặc gói tập"
          value={term}
          onChange={(e) => setTerm(e.target.value)}
        />
        <div className="cards">
          {items
            .filter(
              (h) =>
                h.DangKinhDoanh &&
                h.TenSanPham.toLowerCase().includes(term.toLowerCase()),
            )
            .map((h) => {
              const Icon =
                h.LoaiHangMuc === "PT"
                  ? Dumbbell
                  : h.LoaiHangMuc !== "Sản phẩm"
                    ? Ticket
                    : h.TenSanPham.includes("Bình")
                      ? BottleWine
                      : Package;
              return (
                <button
                  className="card"
                  key={h.MaHM}
                  onClick={() => change(h, 1)}
                >
                  <div className="row">
                    <i>
                      <Icon />
                    </i>
                    <Plus size={18} />
                  </div>
                  <small>{h.LoaiHangMuc}</small>
                  <b>{h.TenSanPham}</b>
                  <span>{money(h.Gia)}</span>
                </button>
              );
            })}
        </div>
      </div>
      <form onSubmit={pay} onChange={() => setKey(crypto.randomUUID())}>
        <h2>Đơn hàng</h2>
        <div className="row">
          <Field name="member" label="Mã hội viên" required min="1" value="1" />
          <Field name="staff" label="Mã nhân viên" min="1" required value="1" />
        </div>
        {!cart.length && <p className="empty">Chọn hàng để thêm vào đơn</p>}
        {cart.map((l) => (
          <div className="row line" key={l.MaHM}>
            <div>
              <b>{l.name}</b>
              <p>{money(l.DonGia * l.SoLuong)}</p>
            </div>
            <div className="row">
              <button type="button" onClick={() => change(l, -1)}>
                <Minus size={14} />
              </button>
              {l.SoLuong}
              <button type="button" onClick={() => change(l, 1)}>
                <Plus size={14} />
              </button>
            </div>
          </div>
        ))}
        <label>
          Giảm giá (₫)
          <input
            type="number"
            min="0"
            max={total}
            value={discount}
            onChange={(e) => setDiscount(+e.target.value)}
          />
        </label>
        <label>
          Thanh toán mô phỏng
          <select name="method">
            <option>Tiền mặt</option>
            <option>VNPay</option>
            <option>Thẻ</option>
          </select>
        </label>
        <div className="row">
          <b>Thực thu</b>
          <h2>{money(total - discount)}</h2>
        </div>
        <button className="primary full" disabled={!cart.length}>
          Xác nhận thanh toán
        </button>
      </form>
    </div>
  );
}
function Inventory({ items, stock, branches, run, reload, setNotice }) {
  const products = items.filter((i) => i.LoaiHangMuc === "Sản phẩm");
  const [edit, setEdit] = useState(null);
  function save(e) {
    e.preventDefault();
    const form = e.currentTarget;
    const d = Object.fromEntries(new FormData(form));
    run(async () => {
      if (d.action)
        await api("stock", {
          item: +d.item,
          branch: +d.branch,
          action: d.action,
          amount: +d.amount,
        });
      else
        await api("product", {
          item: edit?.MaHM ?? null,
          name: d.name,
          price: +d.price,
          active: !!d.active,
        });
      form.reset();
      setEdit(null);
      await reload();
      setNotice("Đã lưu thay đổi.");
    });
  }
  return (
    <>
      <div className="pair">
        <form key={edit?.MaHM} onSubmit={save}>
          <h2>{edit ? "Sửa sản phẩm" : "Thêm sản phẩm"}</h2>
          <Field
            label="Tên sản phẩm"
            name="name"
            type="text"
            value={edit?.TenSanPham}
            required
            maxLength="150"
          />
          <Field
            label="Giá bán (₫)"
            name="price"
            value={edit?.Gia}
            min="1"
            required
          />
          <label>
            <input
              type="checkbox"
              name="active"
              defaultChecked={edit?.DangKinhDoanh ?? true}
            />{" "}
            Đang kinh doanh
          </label>
          <div className="row">
            <button className="primary">Lưu sản phẩm</button>
            {edit && (
              <button type="button" onClick={() => setEdit(null)}>
                Hủy
              </button>
            )}
          </div>
        </form>
        <form onSubmit={save}>
          <h2>Quản lý tồn kho</h2>
          <Branch branches={branches} />
          <label>
            Sản phẩm
            <select name="item" required>
              {products.map((i) => (
                <option key={i.MaHM} value={i.MaHM}>
                  {i.TenSanPham}
                </option>
              ))}
            </select>
          </label>
          <div className="row">
            <label>
              Thao tác
              <select name="action">
                <option value="adjust">Điều chỉnh (+/−)</option>
                <option value="open">Mở bán</option>
                <option value="close">Ngừng bán</option>
              </select>
            </label>
            <Field label="Số lượng" name="amount" value="0" required />
          </div>
          <button className="primary">Cập nhật kho</button>
        </form>
      </div>
      <section>
        <h2>Tồn theo chi nhánh</h2>
        <Table
          heads={["Chi nhánh", "Sản phẩm", "Tồn"]}
          rows={stock.map((k) => [k.MaCN, k.TenSanPham, k.SoLuongTon])}
        />
      </section>
      <section>
        <h2>Danh mục sản phẩm</h2>
        <Table
          heads={["Mã", "Tên", "Giá", "Trạng thái", ""]}
          rows={products.map((i) => [
            i.MaHM,
            i.TenSanPham,
            money(i.Gia),
            i.DangKinhDoanh ? "Đang bán" : "Ngừng bán",
            <button
              onClick={() => {
                setEdit(i);
                window.scrollTo(0, 0);
              }}
            >
              Sửa
            </button>,
          ])}
        />
      </section>
    </>
  );
}

function History({ branches, run, show }) {
  const [rows, setRows] = useState([]);
  function search(e) {
    e.preventDefault();
    const d = Object.fromEntries(new FormData(e.currentTarget));
    run(async () =>
      setRows(
        (
          await api("receipts", {
            invoice: +d.invoice || null,
            member: +d.member || null,
            staff: +d.staff || null,
            branch: +d.branch || null,
            from: d.from || null,
            to: d.to || null,
          })
        )[0],
      ),
    );
  }
  return (
    <>
      <form className="filters" onSubmit={search}>
        <Branch branches={branches} all />
        <Field label="Mã hóa đơn" name="invoice" />
        <Field label="Hội viên" name="member" />
        <Field label="Nhân viên" name="staff" />
        <Field label="Từ ngày" name="from" type="date" />
        <Field label="Đến ngày" name="to" type="date" />
        <button className="primary">Tra cứu</button>
      </form>
      <section>
        <h2>Kết quả · tối đa 100 đơn mới nhất</h2>
        <Table
          heads={["Mã", "Ngày lập", "Chi nhánh", "Hội viên", "Thực thu", ""]}
          rows={rows.map((h) => [
            h.MaHD,
            h.NgayLap,
            h.MaCN,
            h.MaHV,
            money(h.TongTien),
            <button onClick={() => run(() => show(h.MaHD))}>Biên nhận</button>,
          ])}
        />
      </section>
    </>
  );
}
function Reports({ branches, items, run }) {
  const [result, setResult] = useState(null);
  function search(e) {
    e.preventDefault();
    const d = Object.fromEntries(new FormData(e.currentTarget));
    const branch = +d.branch || null;
    run(async () => {
      const [sales, products] = await api("sales", {
        from: d.from,
        to: d.to,
        branch,
        type: d.type || null,
      });
      const [hours] = await api("capacity", { day: d.day, branch });
      setResult({ sales, products, hours, ...d });
    });
  }
  return (
    <>
      <form className="filters" onSubmit={search}>
        <Branch branches={branches} all />
        <Field label="Từ ngày" name="from" type="date" required value={month} />
        <Field label="Đến ngày" name="to" type="date" required value={today} />
        <label>
          Loại hàng bán chạy
          <select name="type">
            <option value="">Tất cả</option>
            {[...new Set(items.map((i) => i.LoaiHangMuc))].map((t) => (
              <option key={t}>{t}</option>
            ))}
          </select>
        </label>
        <Field
          label="Ngày đo lấp đầy"
          name="day"
          type="date"
          value={today}
          required
        />
        <button className="primary">Xem báo cáo</button>
      </form>
      {result && (
        <>
          <section>
            <h2>
              Doanh thu thực thu · {result.from} — {result.to}
            </h2>
            <Table
              heads={["Chi nhánh", "Đơn", "Thực thu"]}
              rows={result.sales.map((s) => [
                s.MaCN,
                s.SoDon,
                money(s.ThucThu),
              ])}
            />
          </section>
          <section>
            <h2>Bán chạy · {result.type || "Tất cả"}</h2>
            <Table
              heads={["Chi nhánh", "Hàng mục", "Đã bán", "Trước giảm giá"]}
              rows={result.products.map((p) => [
                p.MaCN,
                p.TenSanPham,
                p.DaBan,
                money(p.TruocGiam),
              ])}
            />
          </section>
          <section>
            <h2>Lấp đầy theo giờ · {result.day}</h2>
            <Table
              heads={["Chi nhánh", "Giờ", "Có mặt", "Sức chứa", "Lấp đầy"]}
              rows={result.hours.map((h) => [
                h.MaCN,
                h.Gio + ":00",
                h.SoNguoi,
                h.SucChua,
                h.TyLe + "%",
              ])}
            />
          </section>
        </>
      )}
    </>
  );
}
createRoot(document.getElementById("root")).render(<App />);
