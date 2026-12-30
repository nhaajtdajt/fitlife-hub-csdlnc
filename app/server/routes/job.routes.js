import { createRouter } from "./createRouter.js";
import { emptyBody } from "../dtos/common.dto.js";
import * as controller from "../controllers/job.controller.js";

const router = createRouter("Tác vụ định kỳ");

router.post("/tac-vu/hoan-thanh-lich", "Hoàn thành lịch PT đến giờ", emptyBody, controller.completeAppointments);
router.post("/tac-vu/dong-phien", "Đóng phiên quá hạn", emptyBody, controller.closeExpiredVisits);
router.post("/tac-vu/dong-bo-chi-nhanh", "Đồng bộ chi nhánh nhân viên", emptyBody, controller.syncBranches);
router.post("/tac-vu/tinh-lai-hang", "Tính lại hạng đầu năm", emptyBody, controller.resetTiers);

export default router;
