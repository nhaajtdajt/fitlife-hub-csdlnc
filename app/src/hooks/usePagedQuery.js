import { useEffect, useState } from "react";
import { useQuery } from "./useQuery.js";

export function usePagedQuery(query, params, enabled = true) {
  const [search, setSearch] = useState("");
  const [q, setQuery] = useState("");
  const [pageSize, setPageSize] = useState(20);
  const [page, setPage] = useState(1);
  useEffect(() => {
    const timer = setTimeout(() => setQuery(search.trim()), 300);
    return () => clearTimeout(timer);
  }, [search]);

  // Khi đổi điều kiện, luôn truy vấn từ trang 1 ngay trong lần render đó.
  const filters = JSON.stringify([params, q, pageSize]);
  const [previous, setPrevious] = useState({ query, filters });
  if (previous.query !== query || previous.filters !== filters) {
    setPrevious({ query, filters });
    setPage(1);
  }
  const result = useQuery(query, { ...params, q: q || undefined, page, pageSize }, enabled);
  const meta = result.dl?.[1]?.[0];
  useEffect(() => {
    // Một thao tác ghi có thể làm mất dòng cuối cùng của trang cuối.
    if (meta && page > Math.max(1, meta.totalPages)) setPage(Math.max(1, meta.totalPages));
  }, [meta, page]);

  return { ...result, meta, search, setSearch, setPage, setPageSize };
}
