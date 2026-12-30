import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/invoice.dto.js";
import * as controller from "../controllers/invoice.controller.js";

const router = createRouter("Hóa đơn");

router.post("/thanh-toan", "Lập hóa đơn, trừ kho và cập nhật gói, điểm", dto.checkoutDto, controller.checkout);
router.get("/hoa-don", "Tra cứu hóa đơn", dto.getInvoicesDto, controller.getInvoices);

export default router;
