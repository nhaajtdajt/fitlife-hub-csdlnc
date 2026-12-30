import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/inventory.dto.js";
import * as controller from "../controllers/inventory.controller.js";

const router = createRouter("Kho hàng");

router.post("/kho", "Mở bán tại chi nhánh", dto.openStockDto, controller.openStock);
router.patch("/kho/:MaCN/:MaHM", "Điều chỉnh lượng tồn theo chênh lệch", dto.adjustStockDto, controller.adjustStock);
router.delete("/kho/:MaCN/:MaHM", "Ngừng bán khi tồn kho bằng 0", dto.closeStockDto, controller.closeStock);

export default router;
