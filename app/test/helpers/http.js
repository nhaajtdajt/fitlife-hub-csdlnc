// GET dùng query string. Gửi cả false và 0, bỏ trường chưa chọn.
export function requestOptions(method, path, data = {}) {
  const url = "/api/" + path;
  if (method === "GET") {
    const params = new URLSearchParams();
    for (const [key, value] of Object.entries(data)) {
      if (value != null) params.set(key, value);
    }
    return [params.size ? url + "?" + params : url, { method }];
  }
  if (method === "DELETE") return [url, { method }];
  return [url, { method, headers: { "Content-Type": "application/json" }, body: JSON.stringify(data) }];
}
