import { z } from "zod";
import { id, urlId } from "./common.dto.js";

export const openStockDto = z.strictObject({
  MaCN: id,
  MaHM: id,
  Luong: z.int32().nonnegative(),
});

export const adjustStockDto = z.strictObject({
  MaCN: urlId,
  MaHM: urlId,
  Luong: z.int32(),
});

export const closeStockDto = z.strictObject({
  MaCN: urlId,
  MaHM: urlId,
});
