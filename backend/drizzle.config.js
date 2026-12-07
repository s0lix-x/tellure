"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const drizzle_kit_1 = require("drizzle-kit");
const dotenv_1 = __importDefault(require("dotenv"));
dotenv_1.default.config();
const dbSslCaBase64 = process.env.DB_SSL_CA_BASE64;
const ssl = dbSslCaBase64
    ? {
        ca: Buffer.from(dbSslCaBase64, "base64").toString("utf8"),
        rejectUnauthorized: true,
    }
    : undefined;
exports.default = (0, drizzle_kit_1.defineConfig)({
    schema: "./src/config/schema.ts",
    dialect: "mysql",
    dbCredentials: {
        host: process.env.DB_HOST,
        port: Number(process.env.DB_PORT || 3306),
        user: process.env.DB_USER,
        password: process.env.DB_PASSWORD,
        database: process.env.DB_NAME,
        ...(ssl ? { ssl } : {}),
    },
});
