import { z } from "zod";
import { money, urlId } from "./common.dto.js";

export const createProductDto = z.strictObject({
  Ten: z.string().max(150),
  Gia: money,
  Ban: z.boolean(),
});

export const replaceProductDto = createProductDto.extend({ MaHM: urlId });
