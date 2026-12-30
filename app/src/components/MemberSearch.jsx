import { useEffect } from "react";
import { useToast } from "../context/ToastContext.jsx";
import { useAction } from "../hooks/useAction.js";
import { khoaTim } from "../lib/forms.js";
import { Field } from "./Fields.jsx";
import { memberApi } from "../api/member.api.js";

export function MemberSearch({ nhan = "Tìm hội viên", xong, nut = "Tìm", tuDong }) {
  const [goi, dang] = useAction();
  const bao = useToast();
  const tim = async (chu) => {
    const k = khoaTim(chu);
    if (!k) return bao("Nhập số điện thoại (10 số), CCCD (12 số) hoặc mã hội viên.", true);
    const kq = k.MaHV ? await goi(memberApi.getMember, k) : await goi(memberApi.findMember, k);
    if (!kq) return;
    if (!kq[0].length) return bao("Không tìm thấy hội viên nào khớp.", true);
    xong({ ...kq[0][0], goi: kq[1] });
  };
  useEffect(() => {
    if (tuDong) tim(String(tuDong));
  }, [tuDong]);
  return (
    <form
      className="tim"
      onSubmit={(e) => {
        e.preventDefault();
        tim(new FormData(e.target).get("tim"));
      }}
    >
      <Field nhan={nhan} name="tim" placeholder="SĐT, CCCD hoặc mã hội viên" autoComplete="off" required />
      <button className="nut" disabled={dang}>
        {nut}
      </button>
    </form>
  );
}
