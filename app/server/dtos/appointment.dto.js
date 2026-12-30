import { z } from "zod";
import { date, hour, id, longId, urlId } from "./common.dto.js";

export const getAvailableSlotsDto = z.strictObject({
  MaCN: urlId,
  Ngay: date,
  MaNV: urlId.nullish(),
});

export const createAppointmentDto = z.strictObject({
  MaHV: id,
  MaNV: id,
  MaCN: id,
  Ngay: date,
  Gio: hour,
});

export const cancelAppointmentDto = z.strictObject({
  MaHV: id,
  MaLH: longId,
});

export const rateAppointmentDto = z.strictObject({
  MaHV: id,
  MaLH: longId,
  Diem: z.int().min(1).max(5),
  NhanXet: z.string().max(1000).nullish(),
});

export const getTrainingHistoryDto = z.strictObject({
  Tu: date,
  Den: date,
  MaHV: urlId.nullish(),
  MaNV: urlId.nullish(),
});

export const getTrainerPerformanceDto = z.strictObject({
  MaCN: urlId,
  Tu: date,
  Den: date,
  MaNV: urlId.nullish(),
});
