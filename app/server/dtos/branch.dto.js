import { z } from "zod";
import { id, time, urlId } from "./common.dto.js";

export const createBranchDto = z.strictObject({
  TenCN: z.string().max(200),
  DiaChi: z.string().max(400),
  SDT: z.string().max(50),
  GioMoCua: time,
  GioDongCua: time,
  SucChua: id,
});

export const replaceBranchDto = createBranchDto.extend({ MaCN: urlId });
