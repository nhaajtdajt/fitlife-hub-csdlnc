import assert from "node:assert/strict";
import { readdirSync } from "node:fs";
import test from "node:test";
import axios from "axios";
import { operations } from "../../server/routes/index.js";
import { readApiConfig } from "../../src/config/env.js";
import { ApiError, client } from "../../src/api/client.js";
import { memberApi } from "../../src/api/member.api.js";
import { employeeApi } from "../../src/api/employee.api.js";
import { inventoryApi } from "../../src/api/inventory.api.js";

function mockAdapter(t, adapter) {
  const original = client.defaults.adapter;
  client.defaults.adapter = t.mock.fn(adapter);
  t.after(() => { client.defaults.adapter = original; });
  return client.defaults.adapter;
}

function capture(t, data = []) {
  const requests = [];
  mockAdapter(t, async (config) => {
    requests.push(config);
    return { status: 200, data, config };
  });
  return requests;
}

test("Cấu hình mặc định, URL và thời gian chờ", () => {
  assert.deepEqual(readApiConfig(), { baseURL: "/api", timeout: 65000 });
  assert.deepEqual(readApiConfig({ VITE_API_BASE_URL: "https://demo.example/api/", VITE_API_TIMEOUT_MS: "8000" }),
    { baseURL: "https://demo.example/api", timeout: 8000 });
  for (const value of ["0", "1.5", "abc"]) assert.throws(() => readApiConfig({ VITE_API_TIMEOUT_MS: value }));
  for (const value of ["api", "//example", "/api?x=1", "https://a:b@example"]) {
    assert.throws(() => readApiConfig({ VITE_API_BASE_URL: value }));
  }
});

test("Mỗi hàm Axios khớp với một method và đường dẫn Express", async (t) => {
  const dir = new URL("../../src/api/", import.meta.url);
  const requests = capture(t);
  const called = [];
  for (const file of readdirSync(dir).filter((name) => name.endsWith(".api.js"))) {
    const module = await import(new URL(file, dir));
    const api = module[file.split(".")[0] + "Api"];
    for (const [id, call] of Object.entries(api)) {
      const op = operations.find((o) => o.id === id);
      assert.ok(op, id);
      const ids = { MaCN: 10, MaHM: 21 };
      await call(ids);
      const req = requests.at(-1);
      assert.equal(req.method, op.method, id);
      assert.equal(req.url, op.path.replace(/:(\w+)/g, (_, key) => ids[key]), id);
      if (["get", "delete"].includes(op.method)) assert.equal(req.data, undefined);
      if (req.data) {
        for (const [, key] of op.path.matchAll(/:(\w+)/g)) assert.ok(!(key in JSON.parse(req.data)));
      }
      called.push(id);
    }
  }
  assert.deepEqual(called.sort(), operations.map((op) => op.id).sort());
  assert.equal(requests.length, operations.length);
});

test("Bộ lọc giữ false, 0, tiếng Việt và bỏ null, nhiều bảng giữ nguyên thứ tự", async (t) => {
  const rows = [[{ MaNV: 1 }], [], [{ MaCN: 1 }]];
  const requests = capture(t, rows);
  const result = await employeeApi.listEmployees({ ChucVu: "Lễ tân", GomDaNghi: false, MaCN: null, n: 0 });
  const url = new URL(client.getUri(requests[0]), "http://localhost");
  assert.deepEqual(Object.fromEntries(url.searchParams), { ChucVu: "Lễ tân", GomDaNghi: "false", n: "0" });
  assert.deepEqual(result, rows);
});

test("Tra cứu riêng tư dùng JSON, điều chỉnh kho chỉ gửi lượng chênh lệch", async (t) => {
  const requests = capture(t);
  for (const data of [{ CCCD: "012345678901" }, { SDT: "0900000000" }]) {
    await memberApi.findMember(data);
    assert.equal(client.getUri(requests.at(-1)), "/api/hoi-vien/tra-cuu");
    assert.deepEqual(JSON.parse(requests.at(-1).data), data);
  }
  await inventoryApi.adjustStock({ MaCN: 1, MaHM: 2, Luong: -5 });
  assert.deepEqual(JSON.parse(requests.at(-1).data), { Luong: -5 });
});

test("Chuẩn hóa lỗi, giữ mã nghiệp vụ, không tự gửi lại thao tác ghi", async (t) => {
  const errors = [
    { response: { status: 409, data: { loi: "Trùng lịch.", ma: 51016 } } },
    { code: "ECONNABORTED" },
    { code: "ERR_NETWORK" },
  ];
  const adapter = mockAdapter(t, async () => { throw errors.shift(); });
  const submit = () => memberApi.registerMember({});
  await assert.rejects(submit, { name: "ApiError", status: 409, ma: 51016, message: "Trùng lịch." });
  await assert.rejects(submit, /quá lâu/);
  await assert.rejects(submit, /Không kết nối/);
  assert.equal(adapter.mock.callCount(), 3);
});

test("Từ chối HTML trả về nhầm và giữ nguyên tín hiệu hủy", async (t) => {
  const requests = capture(t, "<html></html>");
  await assert.rejects(memberApi.getMember({ MaHV: 1 }), ApiError);
  await assert.rejects(memberApi.getMember({ MaHV: 2 }, AbortSignal.abort()), axios.isCancel);
  assert.equal(requests.length, 1);
});
