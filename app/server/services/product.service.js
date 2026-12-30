import { executeList } from "../db/list.js";
import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function getCatalog(dto) {
  return executeList(dto, "d_DanhMuc", {}, "d_DanhMucTrang", {
    MaCN: sql.Int,
    Loai: sql.NVarChar(30),
    DangKinhDoanh: sql.Bit,
    HetHang: sql.Bit,
  });
}

export function saveProduct(dto) {
  return executeProcedure("d_SanPham", { MaHM: null, ...dto }, {
    MaHM: sql.Int,
    Ten: sql.NVarChar(150),
    Gia: sql.BigInt,
    Ban: sql.Bit,
  });
}
