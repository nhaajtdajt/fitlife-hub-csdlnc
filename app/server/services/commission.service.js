import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function getCommissions(dto) {
  return executeProcedure("a_TinhHoaHong", dto, {
    Nam: sql.Int,
    Thang: sql.Int,
    MaNV: sql.Int,
    MaCN: sql.Int,
  });
}

export function getCommissionRates(dto) {
  return executeProcedure("a_MucHoaHong", dto, {
    MaCN: sql.Int,
  });
}

export function setCommissionRate(dto) {
  return executeProcedure("a_DoiMucHoaHong", dto, {
    MaCN: sql.Int,
    Muc: sql.BigInt,
  });
}
