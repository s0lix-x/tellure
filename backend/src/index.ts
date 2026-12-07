import express from "express";
import cors from "cors";
import "dotenv/config";
import type { Request, Response } from "express";
import authRoutes from "./routes/auth.routes";
import cagesRoutes from "./routes/cages.routes";
import servicesRoutes from "./routes/services.routes";
import swaggerUi from "swagger-ui-express";
import { swaggerSpec } from "./config/swagger";
import bookingsRoutes from "./routes/bookings.routes";
import careUpdatesRoutes from "./routes/care-updates.routes";
import usersRoutes from "./routes/users.routes";

const app = express();
const PORT = process.env.PORT || 3000;

app.use(
  cors({
    origin: /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/,
    methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allowedHeaders: ["Content-Type", "Authorization", "Accept"],
  }),
);

app.use(express.json());

app.get("/", (req: Request, res: Response) => {
  res.status(200).json({
    message: "Tellure Api Ready",
  });
});

app.use("/api/auth", authRoutes);

app.use("/api/v1/users", usersRoutes);

app.use("/api/v1/cages", cagesRoutes);

app.use("/api/v1/services", servicesRoutes);

app.use("/api/v1/bookings", bookingsRoutes);

app.use("/api/v1/care-updates", careUpdatesRoutes);

app.use("/api-docs", swaggerUi.serve, swaggerUi.setup(swaggerSpec));

app.listen(PORT, () => console.log(`Server running on port ${PORT}`));
