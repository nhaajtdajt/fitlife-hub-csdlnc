import { z } from "zod";
import { id, money, urlBoolean } from "./common.dto.js";

export const listPackagesDto = z.strictObject({
  ChiDangBan: urlBoolean.nullish(),
});

export const createPackageDto = z.strictObject({
  Ten: z.string().max(300),
  Loai: z.enum(["Gym", "Yoga", "PT", "Spa", "Vé lượt"]),
  Gia: money,
  ThoiHanThang: id.nullish(),
  SoBuoiBanDau: id.nullish(),
});

export const updatePackageDto = z.strictObject({
  MaHM: id,
  Ten: z.string().max(300),
  Gia: money,
  DangKinhDoanh: z.boolean(),
});
