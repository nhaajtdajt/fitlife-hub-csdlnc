import { useEffect, useRef } from "react";
import QRCode from "qrcode";

export function MembershipQR({ ma }) {
  const r = useRef();
  useEffect(() => {
    QRCode.toCanvas(r.current, String(ma), { width: 220, margin: 1 });
  }, [ma]);
  return <canvas ref={r} role="img" aria-label={`Mã QR của gói ${ma}`} />;
}
