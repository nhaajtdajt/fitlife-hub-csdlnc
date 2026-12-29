import express from "express";
import { fileURLToPath } from "node:url";
import { api } from "./api.js";

const app = express();
const dist = fileURLToPath(new URL("../dist", import.meta.url));
app.use("/api", api);
app.use(express.static(dist));
app.get("/{*trang}", (_, res) => res.sendFile("index.html", { root: dist }));
const port = Number(process.env.PORT || 3000);
// Chỉ mở trên máy này: bản demo cho chọn vai trò, không có mật khẩu người dùng.
app.listen(port, "127.0.0.1", () => console.log(`FitLife Hub: http://127.0.0.1:${port}`));
