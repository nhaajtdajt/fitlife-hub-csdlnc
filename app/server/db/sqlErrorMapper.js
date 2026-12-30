import { BusinessError, DatabaseError } from "../exceptions/errors.js";

// Thủ tục của B, C, D đã trả thông báo tiếng Việt. Thủ tục gốc của A dùng tiếng Anh nên dịch theo mã.
const personnelMessages = {
  51101: "Kỳ báo cáo không hợp lệ.",
  51102: "Chi nhánh không tồn tại.",
  51201: "Nhân viên đang được xử lý ở nơi khác. Thử lại sau ít giây.",
  51202: "Nhân viên không tồn tại.",
  51203: "Chi nhánh không tồn tại.",
  51204: "Nhân viên không có đúng một giai đoạn công tác hiện tại, có thể đã nghỉ việc.",
  51205: "Nhân viên đang có lần điều chuyển hoặc nghỉ việc chờ hiệu lực.",
  51206: "Lịch sử công tác bị chồng nhau, cần kiểm tra dữ liệu.",
  51207: "Chi nhánh đến trùng chi nhánh hiện tại.",
  51208: "Còn lịch PT đã đặt từ ngày mai ở chi nhánh cũ. Hủy hoặc đổi các lịch đó trước.",
  51209: "Lịch sử công tác vừa thay đổi. Tải lại rồi thử tiếp.",
  51301: "Có nhân viên đang được xử lý ở nơi khác. Chạy lại sau ít giây.",
  51302: "Có nhân viên bị chồng giai đoạn công tác, chưa đồng bộ ai.",
};
// Tên ràng buộc của bảng, cho trường hợp thủ tục để CHECK/UNIQUE tự chặn.
const constraintMessages = [
  ["UQ_HOI_VIEN_SDT", "Số điện thoại vừa được đăng ký cho hồ sơ khác."],
  ["UQ_HOI_VIEN_CCCD", "CCCD vừa được đăng ký cho hồ sơ khác."],
  ["CK_HANG_MUC_CUNG_CAP_TheoLoai", "Thời hạn hoặc số buổi không đúng với loại gói. Gym, Yoga: 1, 3, 6 hoặc 12 tháng, không có số buổi. PT: 3, 6 hoặc 12 tháng và có số buổi. Spa, Vé lượt: 1 buổi, không có tháng."],
  ["CK_HANG_MUC_CUNG_CAP_Gia", "Giá phải lớn hơn 0."],
  ["CK_CHI_NHANH", "Giờ mở cửa phải trước giờ đóng cửa và sức chứa phải lớn hơn 0."],
  ["DANH_GIA_HLV", "Buổi tập này đã được đánh giá."],
  ["TON_KHO", "Chi nhánh đã mở bán sản phẩm này."],
];
function messageFor(e) {
  const n = e.number;
  if (personnelMessages[n]) return personnelMessages[n];
  if (n >= 51000 && n < 52000) return /[.!?]$/.test(e.message) ? e.message : e.message + ".";
  if (n === 1205) return "Hai thao tác vừa đụng nhau và thao tác này đã được hủy. Thử lại.";
  if (n === 547 || n === 2627 || n === 2601)
    return constraintMessages.find(([ten]) => e.message.includes(ten))?.[1] ?? "Dữ liệu bị trùng hoặc không đúng quy tắc.";
}

export function mapSqlError(error) {
  const message = messageFor(error);
  return message ? new BusinessError(message, error) : new DatabaseError(error);
}
