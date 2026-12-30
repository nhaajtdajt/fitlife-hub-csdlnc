export class AppError extends Error {
  constructor(status, message, code, cause) {
    super(message, { cause });
    this.name = this.constructor.name;
    this.status = status;
    this.code = code;
  }
}

export class ValidationError extends AppError {
  constructor(issues) {
    const fields = issues.map((issue) => issue.path[0] ?? issue.keys?.[0]);
    super(400, `Kiểm tra lại ô: ${[...new Set(fields)].join(", ")}.`);
  }
}

export class NotFoundError extends AppError {
  constructor() {
    super(404, "Không có chức năng này.");
  }
}

export class BusinessError extends AppError {
  constructor(message, cause) {
    super(409, message, cause.number, cause);
  }
}

export class DatabaseError extends AppError {
  constructor(cause) {
    super(500, "Chưa kết nối được cơ sở dữ liệu hoặc có lỗi máy chủ. Xem cửa sổ chạy máy chủ để biết chi tiết.", cause?.number, cause);
  }
}
