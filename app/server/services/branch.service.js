import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function listBranches() {
  return executeProcedure("a_DanhSachChiNhanh");
}

export function saveBranch(dto) {
  return executeProcedure("a_LuuChiNhanh", { MaCN: null, ...dto }, {
    MaCN: sql.Int,
    TenCN: sql.NVarChar(200),
    DiaChi: sql.NVarChar(400),
    SDT: sql.VarChar(50),
    GioMoCua: sql.VarChar(5),
    GioDongCua: sql.VarChar(5),
    SucChua: sql.Int,
  });
}
