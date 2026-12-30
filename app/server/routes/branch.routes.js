import { createRouter } from "./createRouter.js";
import { emptyBody } from "../dtos/common.dto.js";
import * as dto from "../dtos/branch.dto.js";
import * as controller from "../controllers/branch.controller.js";

const router = createRouter("Chi nhánh");

router.get("/chi-nhanh", "Danh sách chi nhánh", emptyBody, controller.listBranches);
router.post("/chi-nhanh", "Thêm chi nhánh", dto.createBranchDto, controller.createBranch);
router.put("/chi-nhanh/:MaCN", "Thay toàn bộ thông tin chi nhánh", dto.replaceBranchDto, controller.replaceBranch);

export default router;
