import { createRouter } from "./createRouter.js";
import { emptyBody } from "../dtos/common.dto.js";
import * as dto from "../dtos/product.dto.js";
import * as controller from "../controllers/product.controller.js";

const router = createRouter("Sản phẩm");

router.get("/danh-muc", "Danh mục và tồn kho", emptyBody, controller.getCatalog);
router.post("/san-pham", "Thêm sản phẩm", dto.createProductDto, controller.createProduct);
router.put("/san-pham/:MaHM", "Thay toàn bộ thông tin sản phẩm", dto.replaceProductDto, controller.replaceProduct);

export default router;
