import { createRouter } from "./createRouter.js";
import { emptyBody } from "../dtos/common.dto.js";
import * as dto from "../dtos/member.dto.js";
import * as controller from "../controllers/member.controller.js";

const router = createRouter("Hội viên");

router.get("/hoi-vien", "Tra hội viên theo mã", dto.getMemberDto, controller.getMember);
router.post("/hoi-vien/tra-cuu", "Tra cứu bằng một trong ba trường MaHV, SDT, CCCD", dto.findMemberDto, controller.findMember);
router.post("/hoi-vien/dang-ky", "Đăng ký hội viên", dto.registerMemberDto, controller.registerMember);
router.patch("/hoi-vien/cap-nhat", "Sửa thông tin hội viên", dto.updateMemberDto, controller.updateMember);
router.get("/hoi-vien/lich-su-diem", "Lịch sử điểm", dto.getPointHistoryDto, controller.getPointHistory);
router.get("/hoi-vien/sap-het-han", "Hội viên sắp hết hạn gói", dto.listExpiringMembershipsDto, controller.listExpiringMemberships);
router.get("/hoi-vien/lau-chua-quay-lai", "Hội viên lâu chưa quay lại", dto.listInactiveMembersDto, controller.listInactiveMembers);
router.get("/hang", "Phân bổ hạng hội viên", emptyBody, controller.getTierDistribution);

export default router;
