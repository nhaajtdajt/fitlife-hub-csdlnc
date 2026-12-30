import sql from "mssql";
import { executeProcedure } from "./execute.js";

// Chỉ chuyển sang truy vấn phân trang khi có tham số mới.
// Các lời gọi cũ (kể cả chi tiết hóa đơn, bán hàng và chọn vai trò) giữ nguyên số tập kết quả.
export async function executeList(dto, original, types, paged, filters = {}, fixed = {}) {
  const { page, pageSize, q } = dto;
  const usePaging =
    page != null || pageSize != null || q != null || Object.keys(filters).some((key) => dto[key] != null);
  if (!usePaging) return executeProcedure(original, dto, types);

  const current = page ?? 1;
  const take = pageSize ?? 20;
  const result = await executeProcedure(
    paged,
    { ...dto, ...fixed, skip: (current - 1) * take, take },
    { ...types, ...filters, skip: sql.BigInt, take: sql.Int, q: sql.NVarChar(100) },
  );
  const meta = result[1][0];
  meta.page = current;
  meta.pageSize = take;
  meta.totalPages = Math.ceil(meta.total / take);
  return result;
}
