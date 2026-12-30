import sql from "mssql";
import { databaseConfig } from "../config/database.config.js";

const pool = new sql.ConnectionPool(databaseConfig);
pool.on("error", (error) => console.error("SQL pool", error.code));
let pending;

export function getPool() {
  // Các request đầu tiên dùng chung một lần kết nối. Cho phép thử lại sau lỗi.
  pending ??= pool.connect().catch((error) => {
    pending = undefined;
    throw error;
  });
  return pending;
}

export async function closePool() {
  pending = undefined;
  await pool.close();
}
