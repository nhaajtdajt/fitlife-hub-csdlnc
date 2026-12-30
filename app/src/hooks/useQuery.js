import { useCallback, useEffect, useState } from "react";

// Tham số là bộ lọc JSON. Cùng giá trị thì không tải lại khi React tạo object mới.
export function useQuery(query, params, enabled = true) {
  const key = JSON.stringify(params ?? {});
  const [version, setVersion] = useState(0);
  const [result, setResult] = useState(null);
  const taiLai = useCallback(() => setVersion((v) => v + 1), []);

  useEffect(() => {
    if (!enabled) {
      setResult(null);
      return;
    }
    const controller = new AbortController();
    const { signal } = controller;
    const finish = (dl, loi) => {
      if (!signal.aborted) setResult({ query, key, version, dl, loi });
    };
    query(JSON.parse(key), signal).then(
      (data) => finish(data, null),
      (error) => finish(null, error.message),
    );
    return () => controller.abort();
  }, [query, key, enabled, version]);

  // Chỉ hiển thị dữ liệu cũ khi làm mới đúng bộ lọc hiện tại.
  const current = enabled && result?.query === query && result.key === key ? result : null;
  const dang = enabled && current?.version !== version;
  return { dl: current?.dl ?? null, loi: dang ? null : (current?.loi ?? null), dang, taiLai };
}
