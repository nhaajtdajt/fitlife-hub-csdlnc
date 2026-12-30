import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/checkin.dto.js";
import * as controller from "../controllers/checkin.controller.js";

const router = createRouter("Cổng ra vào");

router.post("/cong/vao", "Quét vào và ghi phiên tập", dto.checkInDto, controller.checkIn);
router.post("/cong/ra", "Quét ra và đóng phiên tập", dto.checkOutDto, controller.checkOut);
router.get("/cong/hien-dien", "Danh sách đang có mặt", dto.listPresentMembersDto, controller.listPresentMembers);

export default router;
