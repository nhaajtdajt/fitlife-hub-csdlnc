import express from "express";
import sql from "mssql";
import { z } from "zod";
import { goi } from "./db.js";
import { thongBao } from "./loi.js";

// Mỗi kiểu gồm kiểu tham số SQL Server và luật kiểm tra đầu vào. Thủ tục vẫn kiểm tra nghiệp vụ lần nữa.
const ma = [sql.Int, z.int32().positive()];
const so = [sql.Int, z.int32()];
const tien = [sql.BigInt, z.int().nonnegative()];
const chu = (n) => [sql.NVarChar(n), z.string().max(n)];
const chuoi = (n) => [sql.VarChar(n), z.string().max(n)]; // SDT, CCCD là CHAR: gửi VARCHAR để dùng được chỉ mục
const ngay = [sql.VarChar(10), z.iso.date()];
const gio = [sql.VarChar(5), z.string().regex(/^([01]\d|2[0-3]):00$/)];
const gioPhut = [sql.VarChar(5), z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/)];
const bit = [sql.Bit, z.boolean()];
const chon = (...v) => [sql.NVarChar(30), z.enum(v)];
const trong = ([t, k]) => [t, k.nullish()]; // thủ tục có giá trị mặc định: được bỏ qua
const rong = ([t, k]) => [t, k.nullable()]; // thủ tục không có mặc định: phải gửi, có thể là null

// đường dẫn: [thủ tục, tham số]
export const duong = {
  // A: chi nhánh, nhân sự, hoa hồng
  "chi-nhanh": ["a_DanhSachChiNhanh", {}],
  "chi-nhanh/luu": ["a_LuuChiNhanh", { MaCN: rong(ma), TenCN: chu(200), DiaChi: chu(400), SDT: chuoi(50), GioMoCua: gioPhut, GioDongCua: gioPhut, SucChua: ma }],
  "nhan-vien": ["a_DanhSachNhanVien", { MaCN: trong(ma), ChucVu: trong(chon("PT", "Lễ tân", "Quản lý chi nhánh", "Nhân viên bán hàng")), GomDaNghi: trong(bit) }],
  "nhan-vien/ho-so": ["a_HoSoNhanVien", { MaNV: ma }],
  "nhan-vien/tiep-nhan": ["a_TiepNhanNhanVien", { HoTen: chu(200), SDT: chuoi(50), ChucVu: chon("PT", "Lễ tân", "Quản lý chi nhánh", "Nhân viên bán hàng"), LuongCoBan: tien, MaCN: ma }],
  "nhan-vien/cap-nhat": ["a_CapNhatNhanVien", { MaNV: ma, HoTen: chu(200), SDT: chuoi(50), LuongCoBan: tien }],
  "nhan-vien/dieu-chuyen": ["a_DieuChuyenPT", { MaNV: ma, MaCNDich: ma }],
  "nhan-vien/nghi-viec": ["a_NghiViec", { MaNV: ma }],
  "hoa-hong": ["a_TinhHoaHong", { Nam: ma, Thang: ma, MaNV: trong(ma), MaCN: trong(ma) }],
  "hoa-hong/muc": ["a_MucHoaHong", { MaCN: ma }],
  "hoa-hong/doi-muc": ["a_DoiMucHoaHong", { MaCN: ma, Muc: tien }],
  // B: hội viên, gói, hạng
  "hoi-vien": ["b_TraCuuHoiVien", { MaHV: trong(ma), SDT: trong(chuoi(50)), CCCD: trong(chuoi(50)) }],
  "hoi-vien/dang-ky": ["b_DangKyHoiVien", { HoTen: chu(200), SDT: chuoi(50), Email: rong(chuoi(200)), CCCD: chuoi(50), GioiTinh: chon("Nam", "Nữ", "Khác"), NgaySinh: ngay, MaNV: ma }],
  "hoi-vien/cap-nhat": ["b_CapNhatHoiVien", { MaHV: ma, HoTen: chu(200), SDT: chuoi(50), Email: rong(chuoi(200)) }],
  "hoi-vien/lich-su-diem": ["b_LichSuDiem", { MaHV: ma }],
  "hoi-vien/sap-het-han": ["b_SapHetHan", { MaCN: ma, SoNgay: trong(ma) }],
  "hoi-vien/lau-chua-quay-lai": ["b_LauChuaQuayLai", { MaCN: ma, SoNgay: trong(ma) }],
  "hang": ["b_ThongKeHang", {}],
  "goi": ["b_DanhMucGoi", { ChiDangBan: trong(bit) }],
  "goi/them": ["b_ThemGoi", { Ten: chu(300), Loai: chon("Gym", "Yoga", "PT", "Spa", "Vé lượt"), Gia: tien, ThoiHanThang: trong(ma), SoBuoiBanDau: trong(ma) }],
  "goi/sua": ["b_SuaGoi", { MaHM: ma, Ten: chu(300), Gia: tien, DangKinhDoanh: bit }],
  // C: cổng, lịch PT, đánh giá
  "cong/vao": ["C_Vao", { MaGHV: ma, MaCN: ma, ThietBi: chu(100) }],
  "cong/ra": ["C_Ra", { MaGHV: ma, ThietBi: chu(100) }],
  "cong/hien-dien": ["C_HienDien", { MaCN: ma }],
  "lich-pt/trong": ["C_LichTrong", { MaCN: ma, Ngay: ngay, MaNV: trong(ma) }],
  "lich-pt/dat": ["C_Dat", { MaHV: ma, MaNV: ma, MaCN: ma, Ngay: ngay, Gio: gio }],
  "lich-pt/huy": ["C_Huy", { MaHV: ma, MaLH: [sql.BigInt, z.int().positive()] }],
  "lich-pt/danh-gia": ["C_DanhGia", { MaHV: ma, MaLH: [sql.BigInt, z.int().positive()], Diem: [sql.Int, z.int().min(1).max(5)], NhanXet: trong(chu(1000)) }],
  "lich-su-tap": ["C_LichSu", { Tu: ngay, Den: ngay, MaHV: trong(ma), MaNV: trong(ma) }],
  "hieu-suat-pt": ["C_HieuSuat", { MaCN: ma, Tu: ngay, Den: ngay, MaNV: trong(ma) }],
  // D: bán hàng, kho, báo cáo
  "danh-muc": ["d_DanhMuc", {}],
  "san-pham/luu": ["d_SanPham", { MaHM: rong(ma), Ten: chu(150), Gia: tien, Ban: bit }],
  "kho": ["d_Kho", { MaCN: ma, MaHM: ma, TacVu: [sql.VarChar(10), z.enum(["open", "close", "adjust"])], Luong: so }],
  "thanh-toan": ["d_ThanhToan", {
    MaYeuCau: [sql.UniqueIdentifier, z.uuid()], MaNV: ma, MaHV: ma, GiamGia: tien, HinhThuc: [sql.NVarChar(20), z.enum(["Tiền mặt", "VNPay", "Thẻ"])],
    Gio: [sql.NVarChar(sql.MAX), z.array(z.object({ MaHM: ma[1], SoLuong: ma[1], DonGia: z.int().positive() })).min(1).transform((g) => JSON.stringify(g))],
  }],
  "hoa-don": ["d_HoaDon", { MaHD: trong([sql.BigInt, z.int().positive()]), MaHV: trong(ma), MaNV: trong(ma), MaCN: trong(ma), Tu: trong(ngay), Den: trong(ngay) }],
  "doanh-thu": ["d_DoanhThu", { Tu: ngay, Den: ngay, MaCN: trong(ma), Loai: trong(chu(30)) }],
  "doanh-thu/theo-ky": ["d_DoanhThuTheoKy", { Tu: ngay, Den: ngay, Ky: [sql.VarChar(10), z.enum(["ngay", "thang", "quy", "nam"])], MaCN: trong(ma) }],
  "lap-day": ["d_LapDay", { Ngay: ngay, MaCN: trong(ma) }],
  // Tác vụ định kỳ, chạy tay khi demo
  "tac-vu/hoan-thanh-lich": ["C_HoanThanh", {}],
  "tac-vu/dong-phien": ["C_DongPhienQuaHan", {}],
  "tac-vu/dong-bo-chi-nhanh": ["a_DongBoChiNhanh", {}],
  "tac-vu/tinh-lai-hang": ["b_ResetHangDauNam", {}],
  // Trang hiệu năng
  "so-sanh": ["x_SoSanh", { Ma: [sql.VarChar(20), z.enum(["hang", "goi", "doanhthu", "lichpt"])], MaHV: trong(ma), MaCN: trong(ma) }],
  "so-sanh/hoa-hong": ["x_HoaHongSai", { Nam: ma, Thang: ma }],
};

export const api = express.Router();
api.use(express.json({ limit: "100kb" }));
for (const [url, [thuTuc, thamSo]] of Object.entries(duong)) {
  const khuon = z.strictObject(Object.fromEntries(Object.entries(thamSo).map(([k, [, luat]]) => [k, luat])));
  api.post(`/${url}`, async (req, res) => {
    const data = khuon.parse(req.body ?? {});
    // Tham số không gửi thì để thủ tục dùng giá trị mặc định; gửi null thì truyền NULL.
    const input = Object.fromEntries(Object.entries(data).filter(([, v]) => v !== undefined).map(([k, value]) => [k, { type: thamSo[k][0], value }]));
    res.json(await goi(thuTuc, input));
  });
}
api.use((_, res) => res.status(404).json({ loi: "Không có chức năng này." }));
api.use((e, req, res, next) => {
  if (e instanceof z.ZodError) return res.status(400).json({ loi: `Kiểm tra lại ô: ${[...new Set(e.issues.map((i) => i.path[0] ?? i.keys?.[0]))].join(", ")}.` });
  if (e.type === "entity.parse.failed") return res.status(400).json({ loi: "Dữ liệu gửi lên không đúng định dạng." });
  const loi = thongBao(e);
  if (!loi) console.error(req.path, e.number ?? e.code, e.message);
  res.status(loi ? 409 : 500).json({ loi: loi ?? "Chưa kết nối được cơ sở dữ liệu hoặc có lỗi máy chủ. Xem cửa sổ chạy máy chủ để biết chi tiết.", ma: e.number });
});
