import { executeList } from "../db/list.js";
import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function getAvailableSlots(dto) {
  return executeProcedure("C_LichTrong", dto, {
    MaCN: sql.Int,
    Ngay: sql.VarChar(10),
    MaNV: sql.Int,
  });
}

export function createAppointment(dto) {
  return executeProcedure("C_Dat", dto, {
    MaHV: sql.Int,
    MaNV: sql.Int,
    MaCN: sql.Int,
    Ngay: sql.VarChar(10),
    Gio: sql.VarChar(5),
  });
}

export function cancelAppointment(dto) {
  return executeProcedure("C_Huy", dto, {
    MaHV: sql.Int,
    MaLH: sql.BigInt,
  });
}

export function rateAppointment(dto) {
  return executeProcedure("C_DanhGia", dto, {
    MaHV: sql.Int,
    MaLH: sql.BigInt,
    Diem: sql.Int,
    NhanXet: sql.NVarChar(1000),
  });
}

export function getTrainingHistory(dto) {
  return executeList(
    dto,
    "C_LichSu",
    {
      Tu: sql.VarChar(10),
      Den: sql.VarChar(10),
      MaHV: sql.Int,
      MaNV: sql.Int,
    },
    "C_LichSuTrang",
    { Loai: sql.VarChar(3), TrangThai: sql.TinyInt, MaCN: sql.Int },
  );
}

export function getTrainerPerformance(dto) {
  return executeProcedure("C_HieuSuat", dto, {
    MaCN: sql.Int,
    Tu: sql.VarChar(10),
    Den: sql.VarChar(10),
    MaNV: sql.Int,
  });
}
