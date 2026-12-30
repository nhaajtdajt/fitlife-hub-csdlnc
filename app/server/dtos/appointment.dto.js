import { z } from "zod";
import { paging, urlStatus, date, hour, id, longId, urlId } from "./common.dto.js";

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

export const getTrainingHistoryDto = z
  .strictObject({
    ...paging,
    Loai: z.enum(["PT", "Vao"]).optional().describe("Khi phân trang mặc định PT. Vao yêu cầu MaHV."),
    TrangThai: urlStatus.optional().describe("Lịch PT: 0 đã đặt, 1 đã hủy, 2 hoàn thành"),
    MaCN: urlId.optional(),
    Tu: date,
    Den: date,
    MaHV: urlId.nullish(),
    MaNV: urlId.nullish(),
  })
  .refine((v) => v.Loai !== "Vao" || (v.MaHV && v.MaNV == null && v.TrangThai == null), { path: ["Loai"] });

export const getTrainerPerformanceDto = z.strictObject({
  MaCN: urlId,
  Tu: date,
  Den: date,
  MaNV: urlId.nullish(),
});
