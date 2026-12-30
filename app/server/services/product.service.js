import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function getCatalog() {
  return executeProcedure("d_DanhMuc");
}

export function saveProduct(dto) {
  return executeProcedure("d_SanPham", { MaHM: null, ...dto }, {
    MaHM: sql.Int,
    Ten: sql.NVarChar(150),
    Gia: sql.BigInt,
    Ban: sql.Bit,
  });
}
