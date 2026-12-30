import { app } from "./app.js";
import { env } from "./config/env.js";
import { closePool } from "./db/connection.js";

// Bản demo chỉ cho phép truy cập từ máy này.
const server = app.listen(env.PORT, "127.0.0.1", () => {
  console.log(`FitLife Hub: http://127.0.0.1:${env.PORT}`);
});

function shutdown() {
  server.close(() => closePool());
}

process.once("SIGINT", shutdown);
process.once("SIGTERM", shutdown);
