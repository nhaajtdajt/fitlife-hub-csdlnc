import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function listPackages(dto) {
  return executeProcedure("b_DanhMucGoi", dto, {
    ChiDangBan: sql.Bit,
  });
}

export function createPackage(dto) {
  return executeProcedure("b_ThemGoi", dto, {
    Ten: sql.NVarChar(300),
    Loai: sql.NVarChar(30),
    Gia: sql.BigInt,
    ThoiHanThang: sql.Int,
    SoBuoiBanDau: sql.Int,
  });
}

export function updatePackage(dto) {
  return executeProcedure("b_SuaGoi", dto, {
    MaHM: sql.Int,
    Ten: sql.NVarChar(300),
    Gia: sql.BigInt,
    DangKinhDoanh: sql.Bit,
  });
}
