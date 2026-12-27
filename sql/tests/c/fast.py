"""Acceptance test for 10,001 simultaneous arrivals, including queueing."""

import json
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack

from burst import burst, workload
from large import DEST
from run import SQL, connect, script


def verify(c):
    # Compare every fixture key to the single-request rules without caching results.
    c.execute("""DECLARE @d date=dbo.C_Now();
        SELECT COUNT_BIG(*),SUM(CASE WHEN
          IIF(v.DuDieuKien=1 AND @d BETWEEN v.NgayKichHoat AND v.NgayHetHan,1,0)
          <>IIF(q.MaGHV IS NOT NULL AND q.LyDo IS NULL,1,0) THEN 1 ELSE 0 END)
        FROM dbo.GOI_HOI_VIEN g
        LEFT JOIN dbo.C_QuyenCong v WITH(NOEXPAND) ON v.MaGHV=g.MaGHV
        OUTER APPLY dbo.C_Quyen(g.MaGHV,@d) q""")
    assert c.fetchone() == (200000, 0)

    def read():
        c.execute("EXEC dbo.C_TraCongNhanh N'[132001,1,120001,110001,1,999999,null]'")
        return c.fetchone()[0]

    assert read() == "1100100"
    c.execute("BEGIN TRAN")
    try:
        c.execute("EXEC dbo.C_Vao 132001,1,N'Test-fast'")
        c.fetchall()
        assert read() == "0100100"
        c.execute("UPDATE dbo.GOI_HOI_VIEN SET NgayHetHan='20261214' WHERE MaGHV=1")
        assert read() == "0000000"
    finally:
        c.execute("IF @@TRANCOUNT>0 ROLLBACK")
    assert read() == "1100100"
    print("PASS 200000 decisions, duplicate IDs, debit, expiry and rollback")


def run(db):
    if not __debug__ or not re.fullmatch("FitLifeC_Lab_[a-f0-9]{10}", db):
        raise ValueError("Expected isolated lab with assertions enabled")
    reports = []
    with ExitStack() as stack:
        pool = stack.enter_context(ThreadPoolExecutor(6))
        clients = [stack.enter_context(connect(db)) for _ in range(6)]
        c = clients[0].cursor()
        script(c, SQL / "07_gate_fast_c.sql")
        verify(c)
        for conn in clients:
            cur = conn.cursor()
            for proc in ("C_TraCongNhanh", "C_TraQuyenLoat"):
                extra = ",1" if proc == "C_TraQuyenLoat" else ""
                cur.execute(f"EXEC dbo.{proc} N'[1,2,3]'" + extra)
                assert cur.fetchone()[0] == "111"
        for fast in (False, True):
            for i in range(20):
                mixed, keys, expected = workload(i)
                result = burst(
                    clients, 1700, True, keys, expected, fast=fast, executor=pool
                )
                result.update(mixed=mixed, denied=expected.count("0"))
                reports.append(result)
                print(
                    fast,
                    i,
                    result["including_queue"]["max"],
                    result["including_queue"]["ge50"],
                )
    (DEST / "fast.json").write_text(json.dumps(reports, indent=2) + "\n")
    if any(r["including_queue"]["ge50"] for r in reports if r["fast"]):
        raise SystemExit("FAIL latency: at least one lookup >=50ms")
    print("PASS 20 x 10001 under 50 ms")


if __name__ == "__main__":
    run(sys.argv[1])
