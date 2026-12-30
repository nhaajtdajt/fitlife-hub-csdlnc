import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function getRevenue(dto) {
  return executeProcedure("d_DoanhThu", dto, {
    Tu: sql.VarChar(10),
    Den: sql.VarChar(10),
    MaCN: sql.Int,
    Loai: sql.NVarChar(30),
  });
}

export function getRevenueByPeriod(dto) {
  return executeProcedure("d_DoanhThuTheoKy", dto, {
    Tu: sql.VarChar(10),
    Den: sql.VarChar(10),
    Ky: sql.VarChar(10),
    MaCN: sql.Int,
  });
}

export function getOccupancy(dto) {
  return executeProcedure("d_LapDay", dto, {
    Ngay: sql.VarChar(10),
    MaCN: sql.Int,
  });
}
