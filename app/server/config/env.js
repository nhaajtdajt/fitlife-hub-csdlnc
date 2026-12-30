import { z } from "zod";

const port = z.coerce.number().int().min(1).max(65535);

export const env = z.object({
  PORT: port.default(3000),
  DB_SERVER: z.string().default("127.0.0.1"),
  DB_PORT: port.default(1433),
  DB_NAME: z.string().default("FitLife_Demo"),
  DB_USER: z.string().optional(),
  DB_PASSWORD: z.string().optional(),
}).parse(process.env);
