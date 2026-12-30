import { useState } from "react";
import { useQuery } from "../hooks/useQuery.js";
import { so, tien } from "../lib/format.js";
import { ngay, ngayGio } from "../lib/dates.js";
import { Table } from "./Table.jsx";
import { TypeBadge } from "./Badges.jsx";
import { Modal } from "./Modal.jsx";
import { MembershipQR } from "./QRCode.jsx";
import { QueryState } from "./Page.jsx";
import { memberApi } from "../api/member.api.js";

export function MembershipTable({ goi }) {
  const [qr, datQR] = useState(null);
  return (
    <>
      <Table
        dong={goi}
        khoa={(g) => g.MaGHV}
        trong="Chưa có gói nào còn hiệu lực."
        cot={[
          { ten: "Gói", o: (g) => g.TenSanPham },
          { ten: "Loại", o: (g) => <TypeBadge loai={g.LoaiHangMuc} /> },
          { ten: "Dùng được", o: (g) => `${ngay(g.NgayKichHoat)} đến ${ngay(g.NgayHetHan)}` },
          {
            ten: "Còn lại",
            phai: true,
            o: (g) => (g.SoBuoiConLai == null ? "Không giới hạn" : `${g.SoBuoiConLai} buổi`),
          },
          {
            ten: "Mã gói",
            phai: true,
            o: (g) => (
              <button className="nut-chu" onClick={() => datQR(g)}>
                {g.MaGHV}, xem QR
              </button>
            ),
          },
        ]}
      />
      {qr && (
        <Modal tieuDe={qr.TenSanPham} dong={() => datQR(null)}>
          <div className="qr">
            <MembershipQR ma={qr.MaGHV} />
            <p>
              Mã gói <b>{qr.MaGHV}</b>
            </p>
            <p>
              {qr.LoaiHangMuc === "PT"
                ? "Gói PT dùng để đặt lịch, không quét vào cổng được."
                : `Quét ở cổng đến hết ngày ${ngay(qr.NgayHetHan)}.`}
            </p>
          </div>
        </Modal>
      )}
    </>
  );
}

export function PointsHistory({ MaHV }) {
  const t = useQuery(memberApi.getPointHistory, { MaHV });
  return (
    <QueryState t={t}>
      {([ds]) => (
        <Table
          dong={ds}
          khoa={(d) => d.MaHD}
          trong="Chưa có hóa đơn nào."
          cot={[
            { ten: "Lúc", o: (d) => ngayGio(d.NgayLap) },
            { ten: "Hóa đơn", o: (d) => d.MaHD },
            { ten: "Thực thu", phai: true, o: (d) => tien(d.TongTien) },
            { ten: "Điểm", phai: true, o: (d) => "+" + so(d.Diem) },
          ]}
        />
      )}
    </QueryState>
  );
}
