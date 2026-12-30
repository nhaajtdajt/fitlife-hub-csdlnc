import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/report.dto.js";
import * as controller from "../controllers/report.controller.js";

const router = createRouter("Báo cáo");

router.get("/doanh-thu", "Doanh thu theo chi nhánh và hàng mục", dto.getRevenueDto, controller.getRevenue);
router.get("/doanh-thu/theo-ky", "Doanh thu theo kỳ", dto.getRevenueByPeriodDto, controller.getRevenueByPeriod);
router.get("/lap-day", "Tỷ lệ lấp đầy theo giờ", dto.getOccupancyDto, controller.getOccupancy);

export default router;
