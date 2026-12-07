import mysql from 'mysql2/promise';
import { drizzle } from 'drizzle-orm/mysql2';
import * as schema from './schema';
import dotenv from 'dotenv';

dotenv.config();

const dbSslCaBase64 = process.env.DB_SSL_CA_BASE64;
const ssl = dbSslCaBase64
    ? {
          ca: Buffer.from(dbSslCaBase64, 'base64').toString('utf8'),
          rejectUnauthorized: true,
      }
    : undefined;

const pool = mysql.createPool({
    host: process.env.DB_HOST!,
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER!,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME!,
    ...(ssl ? { ssl } : {}),
});

export const db = drizzle(pool, { schema, mode: 'default' });