import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/performance.dto.js";
import * as controller from "../controllers/performance.controller.js";

const router = createRouter("Hiệu năng");

router.get("/so-sanh", "So sánh số trang đọc và thời gian chạy", dto.comparePlansDto, controller.comparePlans);
router.get("/so-sanh/hoa-hong", "Đối chiếu hai cách tính hoa hồng", dto.compareCommissionsDto, controller.compareCommissions);

export default router;
