import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/appointment.dto.js";
import * as controller from "../controllers/appointment.controller.js";

const router = createRouter("Lịch PT");

router.get("/lich-pt/trong", "Xem khung giờ trống", dto.getAvailableSlotsDto, controller.getAvailableSlots);
router.post("/lich-pt/dat", "Đặt lịch PT", dto.createAppointmentDto, controller.createAppointment);
router.patch("/lich-pt/huy", "Hủy lịch PT", dto.cancelAppointmentDto, controller.cancelAppointment);
router.post("/lich-pt/danh-gia", "Đánh giá buổi tập", dto.rateAppointmentDto, controller.rateAppointment);
router.get("/lich-su-tap", "Lịch sử tập và lịch hẹn", dto.getTrainingHistoryDto, controller.getTrainingHistory);
router.get("/hieu-suat-pt", "Hiệu suất PT", dto.getTrainerPerformanceDto, controller.getTrainerPerformance);

export default router;
