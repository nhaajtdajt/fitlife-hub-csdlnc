import { useState } from "react";
import { ToastProvider } from "./context/ToastContext.jsx";
import AppLayout from "./layouts/AppLayout.jsx";
import RoleSelectionPage from "./pages/RoleSelectionPage.jsx";
import { roles } from "./config/roles.js";

function readSession() {
  try {
    const session = JSON.parse(sessionStorage.getItem("phien"));
    return session && Object.hasOwn(roles, session.vt) ? session : null;
  } catch {
    return null;
  }
}

export default function App() {
  // Một phiên cho mỗi tab để có thể demo hai người cùng đặt một PT.
  const [session, setSession] = useState(readSession);
  function changeSession(next) {
    if (next) sessionStorage.setItem("phien", JSON.stringify(next));
    else sessionStorage.removeItem("phien");
    setSession(next);
  }
  return (
    <ToastProvider>
      {session ? (
        <AppLayout phien={session} ra={() => changeSession(null)} />
      ) : (
        <RoleSelectionPage vao={changeSession} />
      )}
    </ToastProvider>
  );
}
