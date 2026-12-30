import { z } from "zod";
import { id, money, urlId } from "./common.dto.js";

export const getCommissionsDto = z.strictObject({
  Nam: urlId,
  Thang: urlId,
  MaNV: urlId.nullish(),
  MaCN: urlId.nullish(),
});

export const getCommissionRatesDto = z.strictObject({
  MaCN: urlId,
});

export const setCommissionRateDto = z.strictObject({
  MaCN: id,
  Muc: money,
});
