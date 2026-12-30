import {
  BarChart3,
  Building2,
  CalendarDays,
  Cog,
  DoorOpen,
  Gauge,
  HeartHandshake,
  Package,
  QrCode,
  ReceiptText,
  ShoppingCart,
  Tag,
  UserRound,
  Users,
} from "lucide-react";
import MembersPage from "../pages/MembersPage.jsx";
import SalesPage from "../pages/SalesPage.jsx";
import CheckinPage from "../pages/CheckinPage.jsx";
import AppointmentsPage from "../pages/AppointmentsPage.jsx";
import InvoicesPage from "../pages/InvoicesPage.jsx";
import MemberCarePage from "../pages/MemberCarePage.jsx";
import InventoryPage from "../pages/InventoryPage.jsx";
import EmployeesPage from "../pages/EmployeesPage.jsx";
import BranchesPage from "../pages/BranchesPage.jsx";
import CatalogPage from "../pages/CatalogPage.jsx";
import ReportsPage from "../pages/ReportsPage.jsx";
import JobsPage from "../pages/JobsPage.jsx";
import PerformancePage from "../pages/PerformancePage.jsx";
import MyMembershipPage from "../pages/MyMembershipPage.jsx";

export const pages = {
  "hoi-vien": ["Hội viên", UserRound, MembersPage],
  "ban-hang": ["Bán hàng", ShoppingCart, SalesPage],
  cong: ["Cổng ra vào", DoorOpen, CheckinPage],
  "lich-pt": ["Lịch PT", CalendarDays, AppointmentsPage],
  "hoa-don": ["Hóa đơn", ReceiptText, InvoicesPage],
  "cham-soc": ["Chăm sóc hội viên", HeartHandshake, MemberCarePage],
  kho: ["Kho hàng", Package, InventoryPage],
  "nhan-su": ["Nhân sự", Users, EmployeesPage],
  "chi-nhanh": ["Chi nhánh", Building2, BranchesPage],
  "danh-muc": ["Gói và sản phẩm", Tag, CatalogPage],
  "bao-cao": ["Báo cáo", BarChart3, ReportsPage],
  "tac-vu": ["Tác vụ định kỳ", Cog, JobsPage],
  "hieu-nang": ["Hiệu năng", Gauge, PerformancePage],
  "cua-toi": ["Gói của tôi", QrCode, MyMembershipPage],
};
