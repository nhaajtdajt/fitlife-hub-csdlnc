import sql from "mssql";

const pool = new sql.ConnectionPool({
  server: process.env.DB_SERVER || "127.0.0.1",
  port: Number(process.env.DB_PORT || 1433),
  database: process.env.DB_NAME || "FitLife_Demo",
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  requestTimeout: 60000,
  options: { trustServerCertificate: true, useUTC: true },
});
let ready;
const connect = () => (ready ??= pool.connect().catch((e) => { ready = undefined; throw e; }));

// CSDL lưu giờ Việt Nam không kèm múi giờ: trả về đúng chữ số đã lưu, không để trình duyệt tự đổi giờ.
const doc = {
  Date: (d) => d.toISOString().slice(0, 10),
  Time: (d) => d.toISOString().slice(11, 16),
  DateTime2: (d) => d.toISOString().slice(0, 19),
  BigInt: Number, // tiền và mã đều nhỏ hơn 2^53
  Decimal: Number,
};
const kieu = (t) => (typeof t === "function" ? t : t?.type)?.name;

export async function goi(thuTuc, thamSo) {
  await connect();
  const req = pool.request();
  for (const [ten, { type, value }] of Object.entries(thamSo)) req.input(ten, type, value);
  const { recordsets } = await req.execute(`dbo.${thuTuc}`);
  return recordsets.map((rows) => {
    const doi = Object.values(rows.columns).map((c) => [c.name, doc[kieu(c.type)]]).filter(([, f]) => f);
    return rows.map((r) => {
      const o = { ...r };
      for (const [c, f] of doi) if (o[c] != null) o[c] = f(o[c]);
      return o;
    });
  });
}
export const dong = () => pool.close();
