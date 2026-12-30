import { createRouter } from "./createRouter.js";
import * as dto from "../dtos/employee.dto.js";
import * as controller from "../controllers/employee.controller.js";

const router = createRouter("Nhân sự");

router.get("/nhan-vien", "Danh sách nhân viên", dto.listEmployeesDto, controller.listEmployees);
router.get("/nhan-vien/ho-so", "Hồ sơ và lịch sử công tác", dto.getEmployeeProfileDto, controller.getEmployeeProfile);
router.post("/nhan-vien/tiep-nhan", "Tiếp nhận nhân viên", dto.hireEmployeeDto, controller.hireEmployee);
router.patch("/nhan-vien/cap-nhat", "Sửa thông tin và lương", dto.updateEmployeeDto, controller.updateEmployee);
router.post("/nhan-vien/dieu-chuyen", "Điều chuyển PT", dto.transferTrainerDto, controller.transferTrainer);
router.patch("/nhan-vien/nghi-viec", "Ghi nhận nghỉ việc", dto.terminateEmploymentDto, controller.terminateEmployment);

export default router;
