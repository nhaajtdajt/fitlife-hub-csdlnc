import { z } from "zod";
import { paging, date, id, money, urlId, urlLongId } from "./common.dto.js";

const cartItem = z.object({ MaHM: id, SoLuong: id, DonGia: z.int().positive() });

export const checkoutDto = z.strictObject({
  MaYeuCau: z.uuid(),
  MaNV: id,
  MaHV: id,
  GiamGia: money,
  HinhThuc: z.enum(["Tiền mặt", "VNPay", "Thẻ"]),
  Gio: z.array(cartItem).min(1),
});

export const getInvoicesDto = z.strictObject({
  ...paging,
  HinhThuc: z.enum(["Tiền mặt", "VNPay", "Thẻ"]).optional(),
  MaHD: urlLongId.nullish(),
  MaHV: urlId.nullish(),
  MaNV: urlId.nullish(),
  MaCN: urlId.nullish(),
  Tu: date.nullish(),
  Den: date.nullish(),
});
