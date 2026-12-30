import { z } from "zod";
import { paging, date, id, urlId } from "./common.dto.js";

export const getMemberDto = z.strictObject({
  MaHV: urlId,
});

export const findMemberDto = z.strictObject({
  MaHV: id.nullish(),
  SDT: z.string().max(50).nullish(),
  CCCD: z.string().max(50).nullish(),
});

export const registerMemberDto = z.strictObject({
  HoTen: z.string().max(200),
  SDT: z.string().max(50),
  Email: z.string().max(200).nullable(),
  CCCD: z.string().max(50),
  GioiTinh: z.enum(["Nam", "Nữ", "Khác"]),
  NgaySinh: date,
  MaNV: id,
});

export const updateMemberDto = z.strictObject({
  MaHV: id,
  HoTen: z.string().max(200),
  SDT: z.string().max(50),
  Email: z.string().max(200).nullable(),
});

export const getPointHistoryDto = z.strictObject({
  MaHV: urlId,
});

export const listExpiringMembershipsDto = z.strictObject({
  ...paging,
  MaCN: urlId,
  SoNgay: urlId.nullish(),
});

export const listInactiveMembersDto = z.strictObject({
  ...paging,
  MaCN: urlId,
  SoNgay: urlId.nullish(),
});
