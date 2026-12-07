import path from "path";
import multer from "multer";
import { Request, Response, NextFunction } from "express";

const storage = multer.memoryStorage();

const allowedFileTypes = [
  "image/jpeg",
  "image/jpg",
  "image/pjpeg",
  "image/png",
  "image/webp",
];
const allowedExtensions = [".jpg", ".jpeg", ".png", ".webp"];

const upload = multer({
  storage,
  limits: { fileSize: 15 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const extension = path.extname(file.originalname).toLowerCase();
    const isAllowedType =
      allowedFileTypes.includes(file.mimetype) ||
      (file.mimetype === "application/octet-stream" &&
        allowedExtensions.includes(extension));

    if (!isAllowedType) {
      return cb(new Error("Hanya JPG, PNG, dan WEBP yang diperbolehkan."));
    }
    cb(null, true);
  },
});

export const uploadSingleImage = (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  upload.single("image")(req, res, (err: any) => {
    if (err instanceof multer.MulterError && err.code === "LIMIT_FILE_SIZE") {
      return res
        .status(413)
        .json({ success: false, message: "Ukuran file maksimal 15 MB." });
    }
    if (err) {
      return res.status(400).json({ success: false, message: err.message });
    }
    next();
  });
};
