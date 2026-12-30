export function requestLogger(req, res, next) {
  const start = performance.now();
  res.once("finish", () => {
    // Chỉ ghi route khớp, không ghi thông tin hội viên, body hay query string.
    const route = req.route?.path ?? "/(unmatched)";
    const ms = Math.round(performance.now() - start);
    console.info(`${req.method} /api${route} ${res.statusCode} ${ms}ms`);
  });
  next();
}
