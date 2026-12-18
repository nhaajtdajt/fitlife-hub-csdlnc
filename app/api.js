import express from "express";
import sql from "msnodesqlv8";
import { z } from "zod";
import { fileURLToPath } from "node:url";

const connection =
  process.env.FITLIFE_SQL ||
  "Driver={ODBC Driver 18 for SQL Server};Server=localhost;Database=FitLife_D_Kiet_Demo;Trusted_Connection=Yes;TrustServerCertificate=Yes;";

export function query(statement, params = []) {
  return new Promise((resolve, reject) => {
    const sets = [];
    sql.query(
      connection,
      "SET ARITHABORT ON; SET NOCOUNT ON; " + statement,
      params,
      (error, rows, more) => {
        if (error) return reject(error);
        sets.push(rows);
        if (!more) resolve(sets);
      },
    );
  });
}

const id = z.int32().positive();
const money = z.int().nonnegative();
const line = z.object({ MaHM: id, SoLuong: id, DonGia: money.positive() });
const app = express();
app.use(express.json());
app.use(express.static(fileURLToPath(new URL("./dist", import.meta.url))));
app.get("/", (_, res) =>
  res.sendFile(fileURLToPath(new URL("./index.html", import.meta.url))),
);

function route(path, schema, statement, parameters) {
  app.post("/api/d/" + path, async (req, res) => {
    const data = schema.parse(req.body);
    res.json(await query(statement, parameters(data)));
  });
}

route("catalog", z.object({}), "EXEC dbo.d_DanhMuc", () => []);
route(
  "product",
  z.object({
    item: id.nullable(),
    name: z.string().trim().min(1).max(150),
    price: money.positive(),
    active: z.boolean(),
  }),
  "EXEC dbo.d_SanPham ?,?,?,?",
  (d) => [d.item, d.name, d.price, d.active],
);
route(
  "stock",
  z.object({
    branch: id,
    item: id,
    action: z.enum(["open", "close", "adjust"]),
    amount: z.int32(),
  }),
  "EXEC dbo.d_Kho ?,?,?,?",
  (d) => [d.branch, d.item, d.action, d.amount],
);
route(
  "checkout",
  z.object({
    key: z.uuid(),
    staff: id,
    member: id,
    discount: money,
    method: z.enum(["Tiền mặt", "Thẻ", "VNPay"]),
    lines: z.array(line).min(1),
  }),
  "EXEC dbo.d_ThanhToan ?,?,?,?,?,?",
  (d) => [
    d.key,
    d.staff,
    d.member,
    d.discount,
    d.method,
    JSON.stringify(d.lines),
  ],
);
route(
  "receipts",
  z.object({
    invoice: money.positive().nullish(),
    member: id.nullish(),
    staff: id.nullish(),
    branch: id.nullish(),
    from: z.iso.date().nullish(),
    to: z.iso.date().nullish(),
  }),
  "EXEC dbo.d_HoaDon ?,?,?,?,?,?",
  (d) =>
    [d.invoice, d.member, d.staff, d.branch, d.from, d.to].map(
      (v) => v ?? null,
    ),
);
route(
  "sales",
  z.object({
    from: z.iso.date(),
    to: z.iso.date(),
    branch: id.nullable(),
    type: z.string().max(30).nullable(),
  }),
  "EXEC dbo.d_DoanhThu ?,?,?,?",
  (d) => [d.from, d.to, d.branch, d.type],
);
route(
  "capacity",
  z.object({
    day: z.iso.date(),
    branch: id.nullable(),
  }),
  "EXEC dbo.d_LapDay ?,?",
  (d) => [d.day, d.branch],
);

// Driver ODBC có thể làm mất dấu tiếng Việt trong thông báo THROW.
const messages = {
  51003: "Giỏ hàng trống",
  51004: "Mã yêu cầu đã dùng cho đơn khác",
  51005: "Nhân viên không có chi nhánh hợp lệ",
  51006: "Hội viên không tồn tại",
  51007: "Hàng mục ngừng bán hoặc giá đã đổi",
  51008: "Giảm giá không hợp lệ",
  51009: "Chưa mở bán hoặc không đủ tồn kho",
  51010: "Không thể tạo gói hoặc cộng điểm",
  51011: "Tên hoặc giá không hợp lệ",
  51012: "Không tìm thấy sản phẩm",
  51013: "Kiểm tra trạng thái mở bán và số lượng tồn",
  51014: "Khoảng ngày không hợp lệ",
};
app.use((error, req, res, next) => {
  if (error instanceof z.ZodError || error.status === 400)
    return res.status(400).json({ error: "Kiểm tra lại dữ liệu nhập." });
  if (error.code >= 51000 && error.code < 51100)
    return res
      .status(409)
      .json({ error: messages[error.code] || "Thao tác không hợp lệ." });
  if ([2601, 2627, 547].includes(error.code))
    return res
      .status(409)
      .json({ error: "Dữ liệu trùng hoặc vi phạm ràng buộc." });
  console.error(error.message);
  res.status(500).json({ error: "SQL Server chưa xử lý được yêu cầu." });
});
export default app;
