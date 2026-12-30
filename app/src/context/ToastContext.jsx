import { createContext, useCallback, useContext, useState } from "react";
import { X } from "lucide-react";

const ToastContext = createContext(() => {});
export const useToast = () => useContext(ToastContext);
export function ToastProvider({ children }) {
  const [ds, dat] = useState([]);
  const bao = useCallback((chu, loi = false) => {
    const id = Math.random();
    dat((d) => [...d.slice(-2), { id, chu, loi }]);
    setTimeout(() => dat((d) => d.filter((x) => x.id !== id)), loi ? 9000 : 5000);
  }, []);
  return (
    <ToastContext.Provider value={bao}>
      {children}
      <div className="bao" aria-live="polite">
        {ds.map((x) => (
          <div key={x.id} className={x.loi ? "bao-o loi" : "bao-o"}>
            <span>{x.chu}</span>
            <button
              className="tron"
              aria-label="Đóng thông báo"
              onClick={() => dat((d) => d.filter((y) => y.id !== x.id))}
            >
              <X size={16} />
            </button>
          </div>
        ))}
      </div>
    </ToastContext.Provider>
  );
}
