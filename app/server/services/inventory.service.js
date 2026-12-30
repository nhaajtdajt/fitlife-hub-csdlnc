import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function adjustStock(dto) {
  return executeProcedure("d_Kho", dto, {
    MaCN: sql.Int,
    MaHM: sql.Int,
    TacVu: sql.VarChar(10),
    Luong: sql.Int,
  });
}
