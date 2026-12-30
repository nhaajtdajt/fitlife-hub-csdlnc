import { z } from "zod";
import { operations } from "../routes/index.js";

const errors = {
  400: "Sai tham số hoặc JSON",
  405: "Sai phương thức HTTP",
  409: "Vi phạm quy tắc nghiệp vụ",
  413: "Nội dung vượt quá 100 KB",
  500: "Lỗi máy chủ",
};
const errorSchema = {
  type: "object",
  required: ["loi"],
  properties: { loi: { type: "string" }, ma: { type: "integer" } },
};
const recordsets = {
  type: "array",
  items: { type: "array", items: { type: "object", additionalProperties: true } },
};
const tomorrow = new Date(Date.now() + (24 + 7) * 3600000).toISOString().slice(0, 10);
const examples = {
  getMember: { MaHV: 60030 },
  getAvailableSlots: { MaCN: 1, Ngay: tomorrow },
  comparePlans: { Ma: "lichpt" },
  listPresentMembers: { MaCN: 1 },
  findMember: { MaHV: 60030 },
};
const searchFields = {
  listEmployees: "Tên hoặc mã nhân viên",
  getInvoices: "Mã hóa đơn, mã hội viên hoặc mã nhân viên",
  getCatalog: "Tên hoặc mã hàng mục",
  listExpiringMemberships: "Tên hoặc mã hội viên",
  listInactiveMembers: "Tên hoặc mã hội viên",
  listPresentMembers: "Tên hội viên, mã hội viên hoặc mã gói",
  getTrainingHistory: "PT: tên PT, mã PT hoặc mã lịch. Vao: cổng, mã lượt vào hoặc mã gói",
};
const successExamples = {
  getAvailableSlots: [[{ MaNV: 6, Gio: "10:00" }]],
  createAppointment: [[{ MaLH: 73901, MaGHV: 123456 }]],
  checkIn: [[{ MaCI: 264900 }]],
  checkOut: [[{ SoPhienDong: 1 }]],
  checkout: [[{ MaHD: 511001 }]],
};

function json(schema, example) {
  return { "application/json": { schema, example } };
}

function describe({ id, method, schema, summary, tag, path }) {
  const { properties, required = [] } = z.toJSONSchema(schema);
  const parameters = [];
  const body = {};
  for (const [name, field] of Object.entries(properties)) {
    const inPath = path.split("/").includes(":" + name);
    if (inPath || method === "get") {
      parameters.push({
        name, in: inPath ? "path" : "query", required: inPath || required.includes(name),
        schema: field, example: examples[id]?.[name],
      });
    } else {
      body[name] = field;
    }
  }
  const operation = {
    operationId: id, tags: [tag], summary, parameters,
    responses: {
      200: { description: "Mỗi mảng con là một tập kết quả SQL.", content: json(recordsets, successExamples[id]) },
    },
  };
  if (searchFields[id]) {
    parameters.find((p) => p.name === "q").description = searchFields[id];
    operation.description = "Dùng page, pageSize, q hoặc bộ lọc mới để phân trang từ SQL. " +
      "Các tham số cũ vẫn trả kết quả gốc. Tìm tên không phân biệt dấu, tìm mã chính xác.";
    operation.responses[200].description = "Khi phân trang trả [dòng, [{page, pageSize, total, totalPages}]]. " +
      (id === "getCatalog" ? "Nếu có MaCN, tập thứ ba là sản phẩm có thể mở bán." :
        id === "listPresentMembers" ? "present là tổng số phiên trước khi lọc." : "");
  }
  if (Object.keys(body).length) {
    const keys = required.filter((key) => Object.hasOwn(body, key));
    operation.requestBody = {
      required: keys.length > 0,
      content: json({ type: "object", properties: body, required: keys, additionalProperties: false }, examples[id]),
    };
  }
  for (const [status, description] of Object.entries(errors)) {
    operation.responses[status] = { description, content: json(errorSchema) };
  }
  return operation;
}

export const openapi = {
  openapi: "3.1.0",
  info: {
    title: "FitLife Hub",
    version: "2.1.0",
    description: "Dùng thử trực tiếp trên database đang kết nối. Các thao tác ghi sẽ thay đổi dữ liệu. Ngày theo giờ Việt Nam.",
  },
  paths: {},
};

for (const operation of operations) {
  const path = "/api" + operation.path.replace(/:(\w+)/g, "{$1}");
  openapi.paths[path] ??= {};
  openapi.paths[path][operation.method] = describe(operation);
}
