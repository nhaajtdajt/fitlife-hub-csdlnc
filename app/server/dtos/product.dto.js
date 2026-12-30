import { z } from "zod";
import { money, paging, urlBoolean, urlId } from "./common.dto.js";

export const getCatalogDto = z
  .strictObject({
    ...paging,
    MaCN: urlId.optional().describe("Chỉ hàng đã mở bán trong kho chi nhánh"),
    Loai: z.enum(["Gym", "Yoga", "PT", "Spa", "Vé lượt", "Sản phẩm"]).optional(),
    DangKinhDoanh: urlBoolean.optional(),
    HetHang: urlBoolean.optional(),
  })
  .refine((v) => v.HetHang == null || v.MaCN != null, { path: ["MaCN"] });

export const createProductDto = z.strictObject({
  Ten: z.string().max(150),
  Gia: money,
  Ban: z.boolean(),
});

export const replaceProductDto = createProductDto.extend({ MaHM: urlId });
