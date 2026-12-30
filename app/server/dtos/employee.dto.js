import { z } from "zod";
import { paging, id, jobTitle, money, urlBoolean, urlId } from "./common.dto.js";

export const listEmployeesDto = z.strictObject({
  ...paging,
  MaCN: urlId.nullish(),
  ChucVu: jobTitle.nullish(),
  GomDaNghi: urlBoolean.nullish(),
});

export const getEmployeeProfileDto = z.strictObject({
  MaNV: urlId,
});

export const hireEmployeeDto = z.strictObject({
  HoTen: z.string().max(200),
  SDT: z.string().max(50),
  ChucVu: jobTitle,
  LuongCoBan: money,
  MaCN: id,
});

export const updateEmployeeDto = z.strictObject({
  MaNV: id,
  HoTen: z.string().max(200),
  SDT: z.string().max(50),
  LuongCoBan: money,
});

export const transferTrainerDto = z.strictObject({
  MaNV: id,
  MaCNDich: id,
});

export const terminateEmploymentDto = z.strictObject({
  MaNV: id,
});
