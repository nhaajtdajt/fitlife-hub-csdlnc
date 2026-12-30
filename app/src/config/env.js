export function readApiConfig(env = {}) {
  const baseURL = (env.VITE_API_BASE_URL ?? "/api").trim().replace(/\/+$/, "");
  const timeout = Number(env.VITE_API_TIMEOUT_MS ?? 65000);
  if (!/^\/(?!\/)|^https?:\/\//i.test(baseURL) || /[?#\\\s]/.test(baseURL)) {
    throw new Error("VITE_API_BASE_URL phải là đường dẫn như /api hoặc URL HTTP(S) không chứa query hay fragment.");
  }
  const url = new URL(baseURL, "http://localhost");
  if (url.username || url.password) throw new Error("VITE_API_BASE_URL không được chứa thông tin đăng nhập.");
  if (!Number.isInteger(timeout) || timeout < 1 || timeout > 2147483647) {
    throw new Error("VITE_API_TIMEOUT_MS phải là số nguyên từ 1 đến 2147483647.");
  }
  return { baseURL, timeout };
}
