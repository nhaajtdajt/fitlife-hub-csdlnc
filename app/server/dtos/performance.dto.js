import { z } from "zod";
import { urlId } from "./common.dto.js";

export const comparePlansDto = z.strictObject({
  Ma: z.enum(["hang", "goi", "doanhthu", "lichpt"]),
  MaHV: urlId.nullish(),
  MaCN: urlId.nullish(),
});

export const compareCommissionsDto = z.strictObject({
  Nam: urlId,
  Thang: urlId,
});
