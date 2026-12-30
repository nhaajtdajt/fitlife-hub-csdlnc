import { z } from "zod";
import { date, urlId } from "./common.dto.js";

export const getRevenueDto = z.strictObject({
  Tu: date,
  Den: date,
  MaCN: urlId.nullish(),
  Loai: z.string().max(30).nullish(),
});

export const getRevenueByPeriodDto = z.strictObject({
  Tu: date,
  Den: date,
  Ky: z.enum(["ngay", "thang", "quy", "nam"]),
  MaCN: urlId.nullish(),
});

export const getOccupancyDto = z.strictObject({
  Ngay: date,
  MaCN: urlId.nullish(),
});
