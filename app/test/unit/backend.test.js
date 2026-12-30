import test from "node:test";
import assert from "node:assert/strict";
import { openapi } from "../../server/docs/openapi.js";
import { operations } from "../../server/routes/index.js";
import { requestOptions } from "../helpers/http.js";
import { mapSqlError } from "../../server/db/sqlErrorMapper.js";
import { mapRecordsets } from "../../server/db/mapper.js";
import { BusinessError, DatabaseError } from "../../server/exceptions/errors.js";
import { listEmployeesDto } from "../../server/dtos/employee.dto.js";
import { checkoutDto } from "../../server/dtos/invoice.dto.js";
import { createAppointmentDto } from "../../server/dtos/appointment.dto.js";

test("OpenAPI mô tả từng method + URL đúng một lần, GET không có body", () => {
  assert.equal(operations.length, 49);
  assert.equal(new Set(operations.map((op) => op.id)).size, operations.length);
  const entries = Object.values(openapi.paths).flatMap(Object.entries);
  assert.equal(entries.length, operations.length);
  for (const [method, operation] of entries) {
    if (method === "get" || method === "delete") assert.equal(operation.requestBody, undefined);
    for (const param of operation.parameters) {
      if (param.in === "path") assert.equal(param.required, true);
    }
  }
  assert.deepEqual(Object.keys(openapi.paths["/api/lich-pt/trong"]), ["get"]);
  assert.deepEqual(Object.keys(openapi.paths["/api/lich-pt/huy"]), ["patch"]);
  assert.deepEqual(Object.keys(openapi.paths["/api/kho/{MaCN}/{MaHM}"]), ["patch", "delete"]);
});

test("Query qua HTTP giữ false, dấu tiếng Việt và bỏ bộ lọc null", () => {
  const data = { MaCN: 1, GomDaNghi: false, ChucVu: "Lễ tân" };
  const [path, options] = requestOptions("GET", "nhan-vien", { ...data, ignored: null });
  assert.deepEqual(options, { method: "GET" });
  const query = Object.fromEntries(new URL(path, "http://localhost").searchParams);
  assert.deepEqual(listEmployeesDto.parse(query), data);
  for (const input of [{ MaCN: "1e2" }, { MaCN: ["1", "2"] }, { GomDaNghi: "no" }]) {
    assert.equal(listEmployeesDto.safeParse(input).success, false);
  }
});

test("SĐT, CCCD trong body tra cứu, không nằm trên URL", () => {
  const data = { CCCD: "012345678901" };
  const [url, options] = requestOptions("POST", "hoi-vien/tra-cuu", data);
  assert.equal(url, "/api/hoi-vien/tra-cuu");
  assert.deepEqual(JSON.parse(options.body), data);
});

test("DTO đặt lịch yêu cầu mã số nguyên trong JSON và giờ tròn", () => {
  const valid = { MaHV: 1, MaNV: 2, MaCN: 3, Ngay: "2026-12-31", Gio: "10:00" };
  assert.deepEqual(createAppointmentDto.parse(valid), valid);
  for (const bad of [{ MaNV: "2" }, { Gio: "10:30" }, { MaCN: 0 }, { extra: true }]) {
    assert.equal(createAppointmentDto.safeParse({ ...valid, ...bad }).success, false);
  }
  assert.equal(checkoutDto.shape.Gio.safeParse([]).success, false);
});

test("Lỗi SQL đã biết sang 409, lỗi lạ không trả chi tiết máy chủ", () => {
  const conflict = mapSqlError({ number: 51016, message: "PT đã có lịch" });
  assert.ok(conflict instanceof BusinessError);
  assert.equal(conflict.status, 409);
  assert.equal(conflict.code, 51016);
  assert.equal(conflict.message, "PT đã có lịch.");
  const error = mapSqlError(new Error("private server details"));
  assert.ok(error instanceof DatabaseError);
  assert.equal(error.status, 500);
  assert.doesNotMatch(error.message, /private/);
});

test("Giữ thứ tự nhiều tập kết quả, kiểu ngày giờ, tiền và null", () => {
  const rows = [{ Ngay: new Date("2026-12-31T00:00:00Z"), Gia: "120000", Gio: null }];
  rows.columns = Object.fromEntries(["Ngay", "Gia", "Gio"].map((name, i) => [
    name, { name, type: { type: { name: ["Date", "BigInt", "Time"][i] } } },
  ]));
  assert.deepEqual(mapRecordsets([rows, Object.assign([], { columns: {} })]), [
    [{ Ngay: "2026-12-31", Gia: 120000, Gio: null }], [],
  ]);
});

test("Swagger công bố đúng bảy danh sách phân trang và giới hạn kích thước", () => {
  const endpoints = Object.entries(openapi.paths).filter(([, route]) =>
    route.get?.parameters.some((p) => p.name === "page"));
  assert.deepEqual(endpoints.map(([path]) => path).sort(), [
    "/api/cong/hien-dien", "/api/danh-muc", "/api/hoa-don", "/api/hoi-vien/lau-chua-quay-lai",
    "/api/hoi-vien/sap-het-han", "/api/lich-su-tap", "/api/nhan-vien",
  ]);
  for (const [, { get }] of endpoints) {
    const params = Object.fromEntries(get.parameters.map((p) => [p.name, p]));
    assert.equal(params.page.required, false);
    assert.equal(params.pageSize.schema.maximum, 100);
    assert.ok(params.q.description);
  }
});
