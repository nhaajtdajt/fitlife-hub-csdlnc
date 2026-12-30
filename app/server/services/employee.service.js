import { executeList } from "../db/list.js";
import sql from "mssql";
import { executeProcedure } from "../db/execute.js";

export function listEmployees(dto) {
  return executeList(
    dto,
    "a_DanhSachNhanVien",
    {
      MaCN: sql.Int,
      ChucVu: sql.NVarChar(30),
      GomDaNghi: sql.Bit,
    },
    "a_NhanVienTrang",
  );
}

export function getEmployeeProfile(dto) {
  return executeProcedure("a_HoSoNhanVien", dto, {
    MaNV: sql.Int,
  });
}

export function hireEmployee(dto) {
  return executeProcedure("a_TiepNhanNhanVien", dto, {
    HoTen: sql.NVarChar(200),
    SDT: sql.VarChar(50),
    ChucVu: sql.NVarChar(30),
    LuongCoBan: sql.BigInt,
    MaCN: sql.Int,
  });
}

export function updateEmployee(dto) {
  return executeProcedure("a_CapNhatNhanVien", dto, {
    MaNV: sql.Int,
    HoTen: sql.NVarChar(200),
    SDT: sql.VarChar(50),
    LuongCoBan: sql.BigInt,
  });
}

export function transferTrainer(dto) {
  return executeProcedure("a_DieuChuyenPT", dto, {
    MaNV: sql.Int,
    MaCNDich: sql.Int,
  });
}

export function terminateEmployment(dto) {
  return executeProcedure("a_NghiViec", dto, {
    MaNV: sql.Int,
  });
}
