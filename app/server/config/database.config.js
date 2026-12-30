import { env } from "./env.js";

export const databaseConfig = {
  server: env.DB_SERVER,
  port: env.DB_PORT,
  database: env.DB_NAME,
  user: env.DB_USER,
  password: env.DB_PASSWORD,
  requestTimeout: 60000,
  options: { trustServerCertificate: true, useUTC: true },
};
