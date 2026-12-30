import { executeList } from "../db/list.js";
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
  return executeList(
    dto,
    "b_SapHetHan",
    {
      MaCN: sql.Int,
      SoNgay: sql.Int,
    },
    "b_ChamSocTrang",
    { SapHetHan: sql.Bit },
    { SapHetHan: true },
  );
}

export function listInactiveMembers(dto) {
  return executeList(
    dto,
    "b_LauChuaQuayLai",
    {
      MaCN: sql.Int,
      SoNgay: sql.Int,
    },
    "b_ChamSocTrang",
    { SapHetHan: sql.Bit },
    { SapHetHan: false },
  );
}

export function getTierDistribution() {
  return executeProcedure("b_ThongKeHang");
}
