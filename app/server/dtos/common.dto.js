import { z } from "zod";

export const emptyBody = z.strictObject({});
export const id = z.int32().positive();
export const longId = z.int().positive();
export const money = z.int().nonnegative();
export const date = z.iso.date();
export const hour = z.string().regex(/^([01]\d|2[0-3]):00$/);
export const time = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/);
export const jobTitle = z.enum(["PT", "Lễ tân", "Quản lý chi nhánh", "Nhân viên bán hàng"]);

// Query và path đến dưới dạng chuỗi. JSON body dùng trực tiếp id, longId, z.boolean().
const integerFromUrl = (value) =>
  typeof value === "string" && /^\d+$/.test(value) ? Number(value) : value;

export const urlId = z.preprocess(integerFromUrl, id);
export const urlLongId = z.preprocess(integerFromUrl, longId);
export const urlBoolean = z.preprocess((value) => {
  if (value === "true") return true;
  if (value === "false") return false;
  return value;
}, z.boolean());

export const paging = {
  page: urlId.optional().describe("Trang từ 1. Bỏ toàn bộ tham số mới để dùng chế độ cũ."),
  pageSize: z.preprocess(integerFromUrl, z.int().min(1).max(100)).optional().describe("Mặc định 20, tối đa 100"),
  q: z.string().trim().min(1).max(100).optional(),
};
export const urlStatus = z.preprocess(integerFromUrl, z.int().min(0).max(2));
