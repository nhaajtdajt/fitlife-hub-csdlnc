import express from "express";
import { fileURLToPath } from "node:url";
import swaggerPath from "swagger-ui-dist/absolute-path.js";
import { api } from "./routes/index.js";
import { openapi } from "./docs/openapi.js";
import { requestLogger } from "./middlewares/logger.middleware.js";
import { notFound } from "./middlewares/notFound.middleware.js";
import { errorHandler } from "./middlewares/error.middleware.js";

export const app = express();
const dist = fileURLToPath(new URL("../dist", import.meta.url));
const docs = fileURLToPath(new URL("./docs/index.html", import.meta.url));

app.use("/api", requestLogger, (req, res, next) => {
  res.set("Cache-Control", "no-store");
  next();
});
app.use("/api", express.json({ limit: "100kb" }), api, notFound);

app.get("/api-docs", (req, res) => res.sendFile(docs));
app.get("/api-docs/openapi.json", (req, res) => res.json(openapi));
app.use("/api-docs", express.static(swaggerPath(), { index: false }), notFound);

app.use(express.static(dist));
app.get("/{*trang}", (req, res) => res.sendFile("index.html", { root: dist }));
app.use(errorHandler);
