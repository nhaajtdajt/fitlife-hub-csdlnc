import { defineConfig, loadEnv } from "vite";
import react from "@vitejs/plugin-react";
import { readApiConfig } from "./src/config/env.js";

function port(value, name) {
  const n = Number(value);
  if (!Number.isInteger(n) || n < 1 || n > 65535) throw new Error(`${name} phải là số nguyên từ 1 đến 65535.`);
  return n;
}

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), ["PORT", "DEV_PORT", "VITE_"]);
  readApiConfig(env);
  const backend = port(env.PORT ?? 3000, "PORT");
  const frontend = port(env.DEV_PORT ?? 5173, "DEV_PORT");
  if (backend === frontend) throw new Error("DEV_PORT phải khác PORT.");
  return {
    plugins: [react()],
    server: {
      port: frontend,
      strictPort: true,
      proxy: { "/api": `http://127.0.0.1:${backend}` },
    },
  };
});
