import { defineConfig } from "drizzle-kit";
import dotenv from "dotenv";

dotenv.config();

const dbSslCaBase64 = process.env.DB_SSL_CA_BASE64;
const ssl = dbSslCaBase64
  ? {
      ca: Buffer.from(dbSslCaBase64, "base64").toString("utf8"),
      rejectUnauthorized: true,
    }
  : undefined;

export default defineConfig({
  schema: "./src/config/schema.ts",
  dialect: "mysql",
  dbCredentials: {
    host: process.env.DB_HOST!,
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER!,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME!,
    ...(ssl ? { ssl } : {}),
  },
});