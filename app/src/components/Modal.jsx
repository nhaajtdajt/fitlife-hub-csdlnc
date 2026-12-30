import { useEffect, useRef } from "react";
import { X } from "lucide-react";

export function Modal({ tieuDe, dong, children }) {
  const r = useRef();
  useEffect(() => {
    r.current.showModal();
  }, []);
  return (
    <dialog ref={r} onClose={dong} onClick={(e) => e.target === r.current && r.current.close()}>
      <div className="hop">
        <header>
          <h2>{tieuDe}</h2>
          <button className="tron" aria-label="Đóng" onClick={() => r.current.close()}>
            <X size={20} />
          </button>
        </header>
        {children}
      </div>
    </dialog>
  );
}
