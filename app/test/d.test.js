import test from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import app, { query } from "../api.js";

test("Module D • HTTP → SQL Server (database demo)", async (t) => {
  const [[db]] = await query("SELECT DB_NAME() db");
  assert.equal(db.db, "FitLife_D_Kiet_Demo");
  const server = app.listen(0, "127.0.0.1");
  await new Promise((resolve) => server.once("listening", resolve));
  t.after(() => server.close());
  async function post(path, data = {}, expected = 200) {
    const res = await fetch(
      "http://127.0.0.1:" + server.address().port + "/api/d/" + path,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(data),
      },
    );
    const body = await res.json();
    assert.equal(res.status, expected, JSON.stringify(body).slice(0, 200));
    return body;
  }
  const name = "Kiểm thử " + randomUUID();
  await post("product", { item: null, name, price: 100000, active: true });
  const [items] = await post("catalog");
  const item = items.find((row) => row.TenSanPham === name).MaHM;
  const stock = { branch: 1, item, action: "open", amount: 2 };
  await post("stock", stock);
  await post("stock", { ...stock, action: "close" }, 409);
  const order = {
    key: randomUUID(),
    staff: 1,
    member: 1,
    discount: 50000,
    method: "Thẻ",
    lines: [
      { MaHM: item, SoLuong: 1, DonGia: 100000 },
      { MaHM: 3, SoLuong: 2, DonGia: 550000 },
    ],
  };
  const state = async () =>
    (
      await query(
        `
    SELECT SoLuongTon, DiemTichLuy, TongChiTieu,
      (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN WHERE MaHV=1) Goi,
      (SELECT COUNT(*) FROM dbo.CHI_TIET_HOA_DON WHERE MaHM=?) Dong
    FROM dbo.TON_KHO CROSS JOIN dbo.HOI_VIEN WHERE MaCN=1 AND MaHM=? AND MaHV=1`,
        [item, item],
      )
    )[0][0];
  const before = await state();
  await post("checkout", { ...order, staff: 3 }, 409);
  await post("checkout", { ...order, discount: 1300000 }, 409);
  await post(
    "checkout",
    { ...order, lines: [{ MaHM: item, DonGia: 1, SoLuong: 1 }] },
    409,
  );
  // Ép lỗi cập nhật điểm ở B sau khi đã ghi gói và trừ kho.
  const badMember = 1000000 + Math.floor(Math.random() * 100000000);
  await query(
    "INSERT dbo.HOI_VIEN(MaHV,DiemTichLuy) VALUES(?,9223372036854775807)",
    [badMember],
  );
  try {
    await post("checkout", { ...order, member: badMember }, 500);
    const [[counts]] = await query(
      `SELECT (SELECT COUNT(*) FROM dbo.HOA_DON WHERE MaHV=?) HD,
        (SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN WHERE MaHV=?) Goi`,
      [badMember, badMember],
    );
    assert.deepEqual(counts, { HD: 0, Goi: 0 });
  } finally {
    await query("DELETE dbo.HOI_VIEN WHERE MaHV=?", [badMember]);
  }
  assert.deepEqual(await state(), before);
  const [[receipt]] = await post("checkout", order);
  assert.deepEqual(await post("checkout", order), [[receipt]]);
  await post("checkout", { ...order, discount: 0 }, 409);
  const [[header], lines] = await post("receipts", { invoice: receipt.MaHD });
  assert.equal(header.TongTien, 1150000);
  assert.equal(lines.length, 2);
  assert.deepEqual(await state(), {
    SoLuongTon: 1,
    DiemTichLuy: before.DiemTichLuy + 11,
    TongChiTieu: before.TongChiTieu + 1150000,
    Goi: before.Goi + 2,
    Dong: 1,
  });
  const race = await Promise.allSettled(
    [1, 2].map((member) =>
      post("checkout", { ...order, member, key: randomUUID() }),
    ),
  );
  assert.equal(race.filter((r) => r.status === "fulfilled").length, 1);
  assert.match(
    race.find((r) => r.status === "rejected").reason.message,
    /tồn kho/,
  );
  assert.equal((await state()).SoLuongTon, 0);
  await post("stock", { ...stock, action: "close" });
  await post("product", { item, name, price: 200000, active: false });
  const [, old] = await post("receipts", { invoice: receipt.MaHD });
  assert.equal(old.find((row) => row.MaHM === item).DonGia, 100000);
  const [hours] = await post("capacity", { day: "2025-10-01", branch: 1 });
  assert.equal(hours.length, 24);
  assert.equal(hours[0].TyLe, 225);
  const [[sales]] = await post("sales", {
    from: "2025-10-01",
    to: "2025-10-31",
    branch: 1,
    type: null,
  });
  assert.equal(sales.ThucThu, 1785600000);
});
