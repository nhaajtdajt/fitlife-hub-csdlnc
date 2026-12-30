import { ValidationError } from "../exceptions/errors.js";

export function validate(schema) {
  return (req, res, next) => {
    const read = req.method === "GET" || req.method === "HEAD";
    const input = read ? req.query : req.body ?? {};
    if (Array.isArray(input)) return next(new ValidationError([{ path: ["body"] }]));
    // Không cho phép body ghi đè mã tài nguyên đã chỉ định trên URL.
    for (const key of Object.keys(req.params)) {
      if (Object.hasOwn(input, key)) return next(new ValidationError([{ path: [key] }]));
    }
    const data = Object.keys(req.params).length ? { ...input, ...req.params } : input;
    const result = schema.safeParse(data);
    if (!result.success) return next(new ValidationError(result.error.issues));
    req.validated = result.data;
    next();
  };
}
