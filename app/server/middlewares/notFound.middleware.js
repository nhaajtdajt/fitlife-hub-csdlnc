import { NotFoundError } from "../exceptions/errors.js";

export function notFound(req, res, next) {
  next(new NotFoundError());
}
