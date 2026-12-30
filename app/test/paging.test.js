// Chỉ đọc. Dùng bộ dữ liệu của sql/setup_demo.sql.
import assert from "node:assert/strict";
import test, { after, before } from "node:test";
import { once } from "node:events";
import { app } from "../server/app.js";
import { closePool } from "../server/db/connection.js";
import { requestOptions } from "./helpers/http.js";

let server;
before(async () => {
  server = app.listen(0, "127.0.0.1");
  await once(server, "listening");
});
after(async () => {
  server.close();
  await closePool();
});

async function get(path, params, status = 200) {
  const [url] = requestOptions("GET", path, params);
  const response = await fetch(`http://127.0.0.1:${server.address().port}${url}`);
  assert.equal(response.status, status, url);
  return response.json();
}

test("Nhân viên: thứ tự, tìm không dấu, giới hạn trang và metadata khi hết dữ liệu", async () => {
  const [all] = await get("nhan-vien", { MaCN: 1 });
  const [rows, [meta]] = await get("nhan-vien", { MaCN: 1, page: 2, pageSize: 5 });
  assert.deepEqual(rows, all.slice(5, 10));
  assert.deepEqual(meta, { page: 2, pageSize: 5, total: all.length, totalPages: Math.ceil(all.length / 5) });
  const [found, [info]] = await get("nhan-vien", { MaCN: 1, q: " nGuYen " });
  assert.ok(found.some((r) => r.HoTen.includes("Nguyễn")));
  assert.equal(info.pageSize, 20);
  const [empty, [end]] = await get("nhan-vien", { MaCN: 1, page: 2147483647, pageSize: 100 });
  assert.deepEqual(empty, []);
  assert.equal(end.total, all.length);
});

test("Hóa đơn: xem được dòng 101, tra theo mã và vẫn mở được chi tiết cũ", async () => {
  const [first] = await get("hoa-don", { MaCN: 1 });
  assert.equal(first.length, 100);
  const [next, [meta]] = await get("hoa-don", { MaCN: 1, page: 6, pageSize: 20 });
  assert.ok(meta.total > 100 && next[0].MaHD < first.at(-1).MaHD);
  const { MaHD, HinhThucThanhToan: HinhThuc } = next[0];
  const [[invoice], lines] = await get("hoa-don", { MaHD });
  assert.deepEqual(invoice, next[0]);
  assert.ok(lines.length);
  const [matches] = await get("hoa-don", { MaCN: 1, HinhThuc, q: MaHD });
  assert.ok(matches.some((row) => row.MaHD === MaHD));
  assert.ok(matches.every((row) => row.HinhThucThanhToan === HinhThuc));
});

test("Kho: đúng chi nhánh, còn hàng, danh sách mở bán độc lập với trang và từ khóa", async () => {
  const [products, stocks, branches] = await get("danh-muc");
  assert.ok(branches.length >= 12);
  const stock = stocks.filter((s) => s.MaCN === 1);
  const [rows, [meta], available] = await get("danh-muc", { MaCN: 1, HetHang: false, pageSize: 5 });
  assert.equal(meta.total, stock.filter((s) => s.SoLuongTon > 0).length);
  assert.ok(rows.length && rows.every((r) => r.MaCN === 1 && r.SoLuongTon > 0));
  const expected = products.filter(
    (p) => p.LoaiHangMuc === "Sản phẩm" && p.DangKinhDoanh && !stock.some((k) => k.MaHM === p.MaHM),
  );
  assert.deepEqual(
    available.map((r) => r.MaHM),
    expected.map((r) => r.MaHM),
  );
  const [none, [empty], options] = await get("danh-muc", { MaCN: 1, q: "%%%[[[" });
  assert.deepEqual(none, []);
  assert.equal(empty.total, 0);
  assert.deepEqual(options, available);
  const [gym] = await get("danh-muc", { Loai: "Gym", DangKinhDoanh: true });
  assert.ok(gym.length && gym.every((r) => r.LoaiHangMuc === "Gym" && r.DangKinhDoanh));
});

for (const list of ["sap-het-han", "lau-chua-quay-lai"]) {
  test(`Chăm sóc: ${list} khớp thủ tục cũ, tìm được hội viên ngoài trang đầu`, async () => {
    const path = "hoi-vien/" + list;
    const params = { MaCN: 1, SoNgay: 30 };
    const [all] = await get(path, params);
    const [rows, [meta]] = await get(path, { ...params, page: 2, pageSize: 3 });
    assert.equal(meta.total, all.length);
    assert.deepEqual(
      rows.map((r) => r.MaHV),
      all.slice(3, 6).map((r) => r.MaHV),
    );
    if (rows.length) {
      const [one] = await get(path, { ...params, q: rows[0].MaHV });
      assert.deepEqual(one, [rows[0]]);
    }
  });
}

test("Cổng: lọc hết kết quả vẫn giữ tổng số phiên đang mở", async () => {
  const [all] = await get("cong/hien-dien", { MaCN: 1 });
  const [none, [meta]] = await get("cong/hien-dien", { MaCN: 1, q: "%%%[[[" });
  assert.deepEqual(none, []);
  assert.equal(meta.total, 0);
  assert.equal(meta.present, all.length);
  if (all.length) {
    const { MaHV, ThietBiVao } = all[0];
    const [rows] = await get("cong/hien-dien", { MaCN: 1, q: MaHV, ThietBi: ThietBiVao });
    assert.ok(rows.some((r) => r.MaHV === MaHV && r.ThietBiVao === ThietBiVao));
  }
});

test("Lịch sử: phân trang lượt vào và lịch PT độc lập, lọc trạng thái và tên PT", async () => {
  const dates = { Tu: "2000-01-01", Den: "2099-12-31" };
  const member = { MaHV: 60030, ...dates };
  const [visits, pt] = await get("lich-su-tap", member);
  const [rows, [meta]] = await get("lich-su-tap", { ...member, Loai: "Vao", pageSize: 2 });
  assert.equal(meta.total, visits.length);
  assert.deepEqual(rows, visits.slice(0, 2));
  const [, [info]] = await get("lich-su-tap", { ...member, Loai: "PT" });
  assert.equal(info.total, pt.length);
  const [trainers] = await get("nhan-vien", { ChucVu: "PT", MaCN: 1 });
  const { MaNV, HoTen } = trainers[0];
  const [bookings] = await get("lich-su-tap", { ...dates, MaNV, TrangThai: 2, q: HoTen });
  assert.ok(bookings.length && bookings.every((r) => r.MaNV === MaNV && r.TrangThai === 2));
});

test("API từ chối trang và bộ lọc không hợp lệ", async () => {
  for (const params of [{ page: 0 }, { page: 1.5 }, { pageSize: 101 }, { q: " " }, { q: "a".repeat(101) }]) {
    await get("nhan-vien", params, 400);
  }
  await get("danh-muc", { HetHang: false }, 400);
  await get("lich-su-tap", { Tu: "2026-01-01", Den: "2026-12-31", Loai: "Vao", MaNV: 1 }, 400);
});
