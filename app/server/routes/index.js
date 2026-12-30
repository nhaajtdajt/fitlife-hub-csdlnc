import { Router } from "express";
import branchRoutes from "./branch.routes.js";
import employeeRoutes from "./employee.routes.js";
import commissionRoutes from "./commission.routes.js";
import memberRoutes from "./member.routes.js";
import packageRoutes from "./package.routes.js";
import checkinRoutes from "./checkin.routes.js";
import appointmentRoutes from "./appointment.routes.js";
import productRoutes from "./product.routes.js";
import inventoryRoutes from "./inventory.routes.js";
import invoiceRoutes from "./invoice.routes.js";
import reportRoutes from "./report.routes.js";
import jobRoutes from "./job.routes.js";
import performanceRoutes from "./performance.routes.js";

const modules = [
  branchRoutes,
  employeeRoutes,
  commissionRoutes,
  memberRoutes,
  packageRoutes,
  checkinRoutes,
  appointmentRoutes,
  productRoutes,
  inventoryRoutes,
  invoiceRoutes,
  reportRoutes,
  jobRoutes,
  performanceRoutes,
];

export const api = Router();
export const operations = modules.flatMap((module) => module.operations);
for (const module of modules) api.use(module.router);

// Phân biệt URL sai (404) và URL có thật nhưng gọi sai HTTP method (405).
const allowed = new Map();
for (const { method, path } of operations) {
  if (!allowed.has(path)) allowed.set(path, new Set(["OPTIONS"]));
  allowed.get(path).add(method.toUpperCase());
  if (method === "get") allowed.get(path).add("HEAD");
}
for (const [path, methods] of allowed) {
  api.all(path, (req, res) => {
    res.set("Allow", [...methods].join(", "));
    if (req.method === "OPTIONS") return res.sendStatus(204);
    res.status(405).json({ loi: "Phương thức HTTP không phù hợp với đường dẫn này." });
  });
}
