import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function findMember(dto) {
  return executeProcedure("b_TraCuuHoiVien", dto, {
    MaHV: sql.Int,
    SDT: sql.VarChar(50),
    CCCD: sql.VarChar(50),
  });
}

export function registerMember(dto) {
  return executeProcedure("b_DangKyHoiVien", dto, {
    HoTen: sql.NVarChar(200),
    SDT: sql.VarChar(50),
    Email: sql.VarChar(200),
    CCCD: sql.VarChar(50),
    GioiTinh: sql.NVarChar(30),
    NgaySinh: sql.VarChar(10),
    MaNV: sql.Int,
  });
}

export function updateMember(dto) {
  return executeProcedure("b_CapNhatHoiVien", dto, {
    MaHV: sql.Int,
    HoTen: sql.NVarChar(200),
    SDT: sql.VarChar(50),
    Email: sql.VarChar(200),
  });
}

export function getPointHistory(dto) {
  return executeProcedure("b_LichSuDiem", dto, {
    MaHV: sql.Int,
  });
}

export function listExpiringMemberships(dto) {
  return executeProcedure("b_SapHetHan", dto, {
    MaCN: sql.Int,
    SoNgay: sql.Int,
  });
}

export function listInactiveMembers(dto) {
  return executeProcedure("b_LauChuaQuayLai", dto, {
    MaCN: sql.Int,
    SoNgay: sql.Int,
  });
}

export function getTierDistribution() {
  return executeProcedure("b_ThongKeHang");
}
