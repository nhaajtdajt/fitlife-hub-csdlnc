import { executeList } from "../db/list.js";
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
  return executeList(
    dto,
    "C_HienDien",
    {
      MaCN: sql.Int,
    },
    "C_HienDienTrang",
    { ThietBi: sql.NVarChar(100) },
  );
}
