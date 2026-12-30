import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function comparePlans(dto) {
  return executeProcedure("x_SoSanh", dto, {
    Ma: sql.VarChar(20),
    MaHV: sql.Int,
    MaCN: sql.Int,
  });
}

export function compareCommissions(dto) {
  return executeProcedure("x_HoaHongSai", dto, {
    Nam: sql.Int,
    Thang: sql.Int,
  });
}
