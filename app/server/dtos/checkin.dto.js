import { z } from "zod";
import { paging, id, urlId } from "./common.dto.js";

export const checkInDto = z.strictObject({
  MaGHV: id,
  MaCN: id,
  ThietBi: z.string().max(100),
});

export const checkOutDto = z.strictObject({
  MaGHV: id,
  ThietBi: z.string().max(100),
});

export const listPresentMembersDto = z.strictObject({
  ...paging,
  ThietBi: z.string().trim().min(1).max(100).optional(),
  MaCN: urlId,
});
