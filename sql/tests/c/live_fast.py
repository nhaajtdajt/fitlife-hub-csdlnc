"""Second series. Use actual VN date while fixtures are valid."""

import json
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack

from burst import burst, workload
from large import DEST
from run import SQL, clock, connect, script


def live(db):
    if not __debug__ or not re.fullmatch("FitLifeC_Lab_[a-f0-9]{10}", db):
        raise ValueError("Expected isolated lab and enabled assertions")
    results = []
    with ExitStack() as stack:
        pool = stack.enter_context(ThreadPoolExecutor(6))
        clients = [stack.enter_context(connect(db)) for _ in range(6)]
        cur = clients[0].cursor()
        cur.execute("SELECT CONVERT(char(8),DATEADD(hour,7,SYSUTCDATETIME()),112)")
        today = cur.fetchone()[0]
        if not "20261213" <= today <= "20261219":
            raise ValueError(
                "Fixture vouchers valid Dec 13–19, 2026. Use fast.py for fixed clock."
            )
        try:
            script(cur, SQL / "03_gate_c.sql")
            script(cur, SQL / "07_gate_fast_c.sql")
            for conn in clients:
                c = conn.cursor()
                c.execute("EXEC dbo.C_TraCongNhanh N'[1,120001,132001]'")
                assert c.fetchone()[0] == "101"
            for i in range(20, 120):
                mixed, keys, expected = workload(i)
                row = burst(
                    clients, 1700, True, keys, expected, fast=True, executor=pool
                )
                row.update(mixed=mixed, day=today, denied=expected.count("0"))
                results.append(row)
        finally:
            clock(cur, "2026-12-15T19:00")
    (DEST / "live_fast.json").write_text(json.dumps(results, indent=2) + "\n")
    times = [r["including_queue"] for r in results]
    print(
        sum(t["ge50"] == 0 for t in times),
        sum(t["ge50"] for t in times),
        max(t["max"] for t in times),
    )
    if any(t["ge50"] for t in times):
        raise SystemExit("FAIL strict maximum")


if __name__ == "__main__":
    live(sys.argv[1])
