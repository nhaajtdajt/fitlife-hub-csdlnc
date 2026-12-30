import { executeList } from "../db/list.js";
import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function checkout(dto) {
  return executeProcedure("d_ThanhToan", { ...dto, Gio: JSON.stringify(dto.Gio) }, {
    MaYeuCau: sql.UniqueIdentifier,
    MaNV: sql.Int,
    MaHV: sql.Int,
    GiamGia: sql.BigInt,
    HinhThuc: sql.NVarChar(20),
    Gio: sql.NVarChar(sql.MAX),
  });
}

export function getInvoices(dto) {
  return executeList(
    dto,
    "d_HoaDon",
    {
      MaHD: sql.BigInt,
      MaHV: sql.Int,
      MaNV: sql.Int,
      MaCN: sql.Int,
      Tu: sql.VarChar(10),
      Den: sql.VarChar(10),
    },
    "d_HoaDonTrang",
    { HinhThuc: sql.NVarChar(20) },
  );
}
