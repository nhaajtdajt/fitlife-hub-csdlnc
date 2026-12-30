import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function checkIn(dto) {
  return executeProcedure("C_Vao", dto, {
    MaGHV: sql.Int,
    MaCN: sql.Int,
    ThietBi: sql.NVarChar(100),
  });
}

export function checkOut(dto) {
  return executeProcedure("C_Ra", dto, {
    MaGHV: sql.Int,
    ThietBi: sql.NVarChar(100),
  });
}

export function listPresentMembers(dto) {
  return executeProcedure("C_HienDien", dto, {
    MaCN: sql.Int,
  });
}
