import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/commission.dto.js";
import * as controller from "../controllers/commission.controller.js";

const router = createRouter("Hoa hồng");

router.get("/hoa-hong", "Tính hoa hồng theo tháng", dto.getCommissionsDto, controller.getCommissions);
router.get("/hoa-hong/muc", "Lịch sử mức hoa hồng", dto.getCommissionRatesDto, controller.getCommissionRates);
router.post("/hoa-hong/doi-muc", "Áp dụng mức hoa hồng mới từ ngày mai", dto.setCommissionRateDto, controller.setCommissionRate);

export default router;
