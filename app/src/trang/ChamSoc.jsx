import { useState } from "react";
import { usePhien } from "../main.jsx";
import { ngay, so, useTai } from "../lib.js";
import { Bang, Tab, Tai, Trang } from "../ui.jsx";

export default function ChamSoc() {
  const { MaCN, cn } = usePhien();
  const [tab, dat] = useState("het");
  const t = useTai(tab === "het" ? "hoi-vien/sap-het-han" : "hoi-vien/lau-chua-quay-lai", { MaCN });
  return (
    <Trang tieuDe="Chăm sóc hội viên" moTa={`Hội viên đăng ký tại ${cn?.TenCN}`}>
      <Tab chon={tab} dat={dat} ds={[["het", "Hết hạn trong 7 ngày"], ["lau", "Chưa quay lại 30 ngày"]]} />
      <Tai t={t}>{([ds]) => <><p>{so(ds.length)} hội viên {tab === "het" ? "có gói Gym hoặc Yoga cuối cùng sắp hết hạn." : "còn gói Gym hoặc Yoga nhưng không đến tập."}</p>
        <Bang dong={ds} khoa={(d) => d.MaHV} trong="Không có ai cần liên hệ." cot={[{ ten: "Hội viên", o: (d) => d.HoTen }, { ten: "Mã", phai: true, o: (d) => d.MaHV }, { ten: "Điện thoại", o: (d) => d.SDT }, ...(tab === "het" ? [{ ten: "Hết hạn", o: (d) => ngay(d.NgayHetHan) }] : [])]} /></>}</Tai>
    </Trang>
  );
}
