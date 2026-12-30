// Chạy chuỗi 10 kịch bản của docs/gd2/kich-ban-tong.md qua API thật, trên database demo.
// Mỗi lần chạy tạo hội viên và PT mới nên chạy lại được nhiều lần.
import test, { after, before } from "node:test";
import assert from "node:assert/strict";
import { app } from "../server/app.js";
import { closePool } from "../server/db/connection.js";
import { requestOptions } from "./helpers/http.js";

let may, goc;
const goi = async (method, duong, body) => {
  const [path, options] = requestOptions(method, duong, body);
  const r = await fetch(goc + path, options);
  return { ma: r.status, dl: await r.json() };
};
const ok = async (method, duong, body) => {
  const r = await goi(method, duong, body);
  assert.equal(r.ma, 200, `${duong}: ${r.dl.loi}`);
  return r.dl;
};
const chan = async (method, duong, body, ma) => {
  const r = await goi(method, duong, body);
  assert.equal(r.ma, 409);
  assert.equal(r.dl.ma, ma, r.dl.loi);
  return r.dl.loi;
};
const ngay = (n) => new Date(Date.now() + 7 * 36e5 + n * 864e5).toISOString().slice(0, 10);
const so = (n) => String(Math.floor(Math.random() * 10 ** n)).padStart(n, "0");
const CN = 1;
let nv, hv, hv2, cn, goiGym, goiPT, lich, pt;

before(async () => {
  may = app.listen(0, "127.0.0.1");
  await new Promise((r) => may.once("listening", r));
  goc = `http://127.0.0.1:${may.address().port}`;
  [[nv]] = [(await ok("GET", "nhan-vien", { MaCN: CN, ChucVu: "Lễ tân" }))[0]];
  cn = (await ok("GET", "chi-nhanh"))[0].find((c) => c.MaCN === CN);
  // Mở cửa cả ngày trong lúc thử để cổng nhận quét ở mọi giờ, trả lại ở cuối.
  const { MucHoaHongMoiBuoi, MaCN, ...c } = cn;
  await ok("PUT", `chi-nhanh/${MaCN}`, { ...c, GioMoCua: "00:00", GioDongCua: "23:59" });
});
after(async () => {
  try {
    if (cn) {
      const { MucHoaHongMoiBuoi, MaCN, ...c } = cn;
      await ok("PUT", `chi-nhanh/${MaCN}`, c);
    }
  } finally {
    may.close();
    await closePool();
  }
});
const dangKy = async (ten) => {
  const [[r]] = await ok("POST", "hoi-vien/dang-ky", { HoTen: ten, SDT: "03" + so(8), Email: null, CCCD: so(12), GioiTinh: "Nữ", NgaySinh: "2000-01-31", MaNV: nv.MaNV });
  return r.MaHV;
};
const mua = (MaHV, Gio, them = {}) => goi("POST", "thanh-toan", { MaYeuCau: crypto.randomUUID(), MaNV: nv.MaNV, MaHV, GiamGia: 0, HinhThuc: "Thẻ", Gio, ...them });

test("B2 tra hội viên: tìm theo mã, SĐT, CCCD ra cùng một người", async () => {
  hv = await dangKy("Kiểm thử Một"); hv2 = await dangKy("Kiểm thử Hai");
  const [[h], g] = await ok("GET", "hoi-vien", { MaHV: hv });
  assert.deepEqual([h.Hang, h.TongChiTieu, h.DiemTichLuy, h.MaCN, g.length], ["Silver", 0, 0, CN, 0]);
  assert.equal((await ok("POST", "hoi-vien/tra-cuu", { SDT: h.SDT }))[0][0].MaHV, hv);
  assert.equal((await ok("POST", "hoi-vien/tra-cuu", { CCCD: h.CCCD }))[0][0].MaHV, hv);
  await chan("POST", "hoi-vien/dang-ky", { HoTen: "Trùng", SDT: h.SDT, Email: null, CCCD: so(12), GioiTinh: "Nam", NgaySinh: "2000-01-01", MaNV: nv.MaNV }, 51406);
});

test("D1, B1 thanh toán: tạo gói, cộng điểm, lên hạng, trừ kho, gửi lại không bán hai lần", async () => {
  const [dm, kho] = await ok("GET", "danh-muc");
  const ton = kho.find((k) => k.MaCN === CN && k.SoLuongTon > 2), sp = dm.find((d) => d.MaHM === ton.MaHM);
  const [ds] = await ok("GET", "goi", { ChiDangBan: true });
  const gym = ds.find((d) => d.LoaiHangMuc === "Gym" && d.ThoiHanThang === 1), g48 = ds.find((d) => d.SoBuoiBanDau === 48);
  const Gio = [{ MaHM: gym.MaHM, SoLuong: 2, DonGia: gym.Gia }, { MaHM: g48.MaHM, SoLuong: 1, DonGia: g48.Gia }, { MaHM: sp.MaHM, SoLuong: 1, DonGia: sp.Gia }];
  const tong = gym.Gia * 2 + g48.Gia + sp.Gia, GiamGia = tong - 20000000 > 0 ? tong - 20000000 : 0;
  const MaYeuCau = crypto.randomUUID();
  const lan1 = await mua(hv, Gio, { MaYeuCau, GiamGia }), lan2 = await mua(hv, Gio, { MaYeuCau, GiamGia });
  assert.equal(lan1.ma, 200, lan1.dl.loi);
  assert.equal(lan1.dl[0][0].MaHD, lan2.dl[0][0].MaHD);
  const [[h], g] = await ok("GET", "hoi-vien", { MaHV: hv }), thu = tong - GiamGia;
  assert.deepEqual([h.TongChiTieu, h.DiemTichLuy, h.Hang], [thu, Math.floor(thu / 100000), thu >= 2e7 ? "Gold" : "Silver"]);
  assert.deepEqual(g.map((x) => x.LoaiHangMuc).sort(), ["Gym", "Gym", "PT"]);
  assert.equal((await ok("GET", "danh-muc"))[1].find((k) => k.MaCN === CN && k.MaHM === sp.MaHM).SoLuongTon, ton.SoLuongTon - 1);
  goiGym = g.find((x) => x.LoaiHangMuc === "Gym").MaGHV; goiPT = g.find((x) => x.LoaiHangMuc === "PT").MaGHV;
  assert.equal((await mua(hv2, [{ MaHM: g48.MaHM, SoLuong: 1, DonGia: g48.Gia }])).ma, 200);
  // Lỗi giữa chừng không để lại gì.
  const loi = await mua(hv2, [{ MaHM: gym.MaHM, SoLuong: 1, DonGia: gym.Gia }, { MaHM: sp.MaHM, SoLuong: 100000, DonGia: sp.Gia }]);
  assert.equal(loi.dl.ma, 51509);
  assert.equal((await ok("GET", "hoi-vien", { MaHV: hv2 }))[1].length, 1);
});

test("C1 cổng: gói Gym vào được, gói PT bị từ chối, quét ra đóng phiên", async () => {
  await ok("POST", "cong/vao", { MaGHV: goiGym, MaCN: CN, ThietBi: "Cổng 1" });
  await chan("POST", "cong/vao", { MaGHV: goiPT, MaCN: CN, ThietBi: "Cổng 1" }, 51001);
  assert.ok((await ok("GET", "cong/hien-dien", { MaCN: CN }))[0].some((x) => x.MaHV === hv && x.HoTen === "Kiểm thử Một"));
  assert.equal((await ok("POST", "cong/ra", { MaGHV: goiPT, ThietBi: "Cổng 2" }))[0][0].SoPhienDong, 1);
});

test("C2 tranh lịch PT: hai người đặt cùng lúc, đúng một người được", async () => {
  [[pt]] = await ok("POST", "nhan-vien/tiep-nhan", { HoTen: "PT kiểm thử", SDT: "03" + so(8), ChucVu: "PT", LuongCoBan: 9000000, MaCN: CN });
  const dat = (MaHV) => goi("POST", "lich-pt/dat", { MaHV, MaNV: pt.MaNV, MaCN: CN, Ngay: ngay(1), Gio: "10:00" });
  const kq = await Promise.all([dat(hv), dat(hv2)]);
  assert.deepEqual(kq.map((k) => k.ma).sort(), [200, 409]);
  assert.equal(kq.find((k) => k.ma === 409).dl.ma, 51016);
  const i = kq.findIndex((k) => k.ma === 200);
  lich = { MaHV: [hv, hv2][i], MaLH: kq[i].dl[0][0].MaLH };
  assert.ok(!(await ok("GET", "lich-pt/trong", { MaCN: CN, Ngay: ngay(1), MaNV: pt.MaNV }))[0].some((k) => k.Gio === "10:00"));
});

test("A2 điều chuyển: bị chặn khi vướng lịch, được khi đã hủy, hiệu lực từ ngày mai", async () => {
  await chan("POST", "nhan-vien/dieu-chuyen", { MaNV: pt.MaNV, MaCNDich: 2 }, 51208);
  await ok("PATCH", "lich-pt/huy", lich);
  assert.equal((await ok("POST", "nhan-vien/dieu-chuyen", { MaNV: pt.MaNV, MaCNDich: 2 }))[0][0].NgayHieuLuc, ngay(1));
  const [[n], ls] = await ok("GET", "nhan-vien/ho-so", { MaNV: pt.MaNV });
  assert.equal(n.MaCNHienTai, CN);
  assert.deepEqual(ls.map((l) => [l.MaCN, l.NgayBatDau, l.NgayKetThuc]), [[2, ngay(1), null], [CN, ngay(0), ngay(0)]]);
  await chan("PATCH", "nhan-vien/nghi-viec", { MaNV: pt.MaNV }, 51205);
  assert.ok(!(await ok("GET", "lich-pt/trong", { MaCN: CN, Ngay: ngay(1), MaNV: pt.MaNV }))[0].length, "PT không còn khung ở chi nhánh cũ");
});

test("C3 tác vụ hoàn thành lịch: chạy lại không làm thêm, không có lịch lỗi", async () => {
  await ok("POST", "tac-vu/hoan-thanh-lich");
  const [[k]] = await ok("POST", "tac-vu/hoan-thanh-lich");
  assert.deepEqual([k.SoLichHoanThanh, k.SoLichLoi], [0, 0]);
});

test("A1 hoa hồng: PT đổi chi nhánh được tính ở cả hai nơi, đúng hơn cách tính cũ", async () => {
  const d = new Date(ngay(0).slice(0, 8) + "01"); d.setUTCDate(0);
  const k = { Nam: d.getUTCFullYear(), Thang: d.getUTCMonth() + 1 };
  const [[tong], nhom] = await ok("GET", "hoa-hong", k), [[ss]] = await ok("GET", "so-sanh/hoa-hong", k);
  assert.equal(tong.SoBatThuong, 0);
  assert.equal(tong.TienTuBuoiHopLe, ss.TienDung);
  assert.notEqual(ss.TienDung, ss.TienSai);
  assert.ok(nhom.length > new Set(nhom.map((n) => n.MaNV)).size);
});

test("D2 doanh thu: tổng theo ngày, tháng và theo báo cáo chung bằng nhau", async () => {
  const k = { Tu: ngay(-40), Den: ngay(0) };
  const cong = (ds) => ds.reduce((s, d) => s + d.ThucThu, 0);
  const a = cong((await ok("GET", "doanh-thu/theo-ky", { ...k, Ky: "ngay" }))[0]);
  assert.ok(a > 0);
  assert.equal(cong((await ok("GET", "doanh-thu/theo-ky", { ...k, Ky: "nam" }))[0]), a);
  assert.equal(cong((await ok("GET", "doanh-thu", k))[0]), a);
});

test("D3 lấp đầy và B3 phân bổ hạng", async () => {
  const [ld] = await ok("GET", "lap-day", { Ngay: ngay(-1) });
  const [branches] = await ok("GET", "chi-nhanh");
  assert.ok(branches.length >= 12);
  assert.equal(ld.length, branches.length * 24);
  assert.ok(Math.max(...ld.map((d) => d.SoNguoi)) > 0);
  const [h] = await ok("GET", "hang");
  assert.deepEqual(h.map((x) => x.Hang), ["Silver", "Gold", "Platinum"]);
  assert.ok(Math.abs(h.reduce((s, x) => s + x.TyLe, 0) - 100) < 0.05);
});

test("Trang hiệu năng: hai cách ra cùng kết quả, cách mới đọc ít trang hơn", async () => {
  for (const Ma of ["hang", "goi", "doanhthu", "lichpt"]) {
    const [[cu, moi]] = await ok("GET", "so-sanh", { Ma });
    assert.equal(cu.KetQua, moi.KetQua, Ma);
    assert.ok(moi.LogicalReads < cu.LogicalReads / 10, `${Ma}: ${cu.LogicalReads} và ${moi.LogicalReads}`);
  }
});

test("Đầu vào sai bị chặn ở API, không lộ lỗi máy chủ", async () => {
  assert.equal((await goi("GET", "hoi-vien", { MaHV: "1; DROP TABLE x" })).ma, 400);
  assert.equal((await goi("GET", "hoi-vien", { La: 1 })).ma, 400);
  assert.equal((await goi("GET", "khong-co")).ma, 404);
  await chan("POST", "hoi-vien/tra-cuu", { SDT: "0' OR '1'='1", MaHV: 1 }, 51408);
  assert.deepEqual((await ok("POST", "hoi-vien/tra-cuu", { SDT: "0' OR '1'='1" }))[0], []);
});

test("Danh mục và kho: thêm, thay thông tin, mở bán, điều chỉnh và ngừng bán", async () => {
  const Ten = "Kiểm thử kho " + crypto.randomUUID();
  await ok("POST", "san-pham", { Ten, Gia: 10000, Ban: true });
  const { MaHM } = (await ok("GET", "danh-muc"))[0].find((item) => item.TenSanPham === Ten);
  await ok("PUT", `san-pham/${MaHM}`, { Ten, Gia: 12000, Ban: true });
  const path = `kho/${CN}/${MaHM}`;
  await ok("POST", "kho", { MaCN: CN, MaHM, Luong: 1 });
  await chan("DELETE", path, {}, 51513);
  await ok("PATCH", path, { Luong: -1 });
  await ok("DELETE", path);
  const [products, stocks] = await ok("GET", "danh-muc");
  assert.equal(products.find((item) => item.MaHM === MaHM).Gia, 12000);
  assert.ok(!stocks.some((row) => row.MaCN === CN && row.MaHM === MaHM));
  await ok("PUT", `san-pham/${MaHM}`, { Ten, Gia: 12000, Ban: false });
});

test("Chặn sai method, mã mâu thuẫn, JSON lỗi, body quá lớn và query trùng", async () => {
  assert.equal((await goi("POST", "lich-pt/trong", {})).ma, 405);
  assert.equal((await goi("PATCH", "kho/1/2", { MaHM: 3, Luong: 1 })).ma, 400);
  assert.equal((await goi("GET", "hoi-vien?MaHV=1&MaHV=2")).ma, 400);
  for (const [body, status] of [["{", 400], [JSON.stringify({ Ten: "a".repeat(102401) }), 413]]) {
    const result = await fetch(goc + "/api/san-pham", {
      method: "POST", headers: { "Content-Type": "application/json" }, body,
    });
    assert.equal(result.status, status);
    assert.ok((await result.json()).loi);
  }
});
