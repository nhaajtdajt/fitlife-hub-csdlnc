import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/package.dto.js";
import * as controller from "../controllers/package.controller.js";

const router = createRouter("Gói tập");

router.get("/goi", "Danh mục gói", dto.listPackagesDto, controller.listPackages);
router.post("/goi/them", "Thêm gói", dto.createPackageDto, controller.createPackage);
router.patch("/goi/sua", "Sửa gói", dto.updatePackageDto, controller.updatePackage);

export default router;
