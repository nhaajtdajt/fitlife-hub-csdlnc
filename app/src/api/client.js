import axios from "axios";
import { readApiConfig } from "../config/env.js";

export class ApiError extends Error {
  constructor(message, status, ma) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.ma = ma;
  }
}

export const client = axios.create(readApiConfig(import.meta.env));

client.interceptors.request.use((config) => {
  if (config.method === "get" || config.method === "delete") {
    delete config.data;
  }
  if (config.params && !(config.params instanceof URLSearchParams)) {
    // Các bộ lọc của FitLife là giá trị đơn. Giữ cả 0 và false.
    const params = new URLSearchParams();
    for (const [key, value] of Object.entries(config.params)) {
      if (value != null) params.set(key, value);
    }
    config.params = params;
  }
  return config;
});

client.interceptors.response.use(
  ({ data, status }) => {
    // Express trả về một mảng các tập kết quả, kể cả khi thủ tục trả nhiều bảng.
    if (!Array.isArray(data) || !data.every(Array.isArray)) {
      throw new ApiError("Phản hồi không đúng định dạng. Kiểm tra địa chỉ API.", status);
    }
    return data;
  },
  (error) => {
    if (axios.isCancel(error)) throw error;
    if (error.response) {
      const { status, data } = error.response;
      const message = typeof data?.loi === "string" ? data.loi : `Máy chủ trả về lỗi HTTP ${status}.`;
      throw new ApiError(message, status, data?.ma);
    }
    if (error.code === "ECONNABORTED" || error.code === "ETIMEDOUT") {
      throw new ApiError("Máy chủ phản hồi quá lâu. Hãy kiểm tra kết quả trước khi gửi lại.");
    }
    throw new ApiError("Không kết nối được máy chủ. Kiểm tra mạng và dịch vụ API.");
  },
);
