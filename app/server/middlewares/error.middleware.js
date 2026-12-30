import { AppError, DatabaseError } from "../exceptions/errors.js";

export function errorHandler(error, req, res, next) {
  if (res.headersSent) return next(error);

  if (error.type === "entity.parse.failed") {
    return res.status(400).json({ loi: "Dữ liệu gửi lên không đúng định dạng." });
  }
  if (error.type === "entity.too.large") {
    return res.status(413).json({ loi: "Dữ liệu gửi lên vượt quá 100 KB." });
  }

  const failure = error instanceof AppError ? error : new DatabaseError(error);
  if (failure.status >= 500) {
    console.error(req.method, req.path, failure.name, failure.code ?? error.cause?.code ?? error.name);
  }
  res.status(failure.status).json({ loi: failure.message, ma: failure.code });
}
