"""One arrival instant, bounded SQL pool. Include queueing and result transfer."""

import json
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack, nullcontext
from threading import Barrier
from time import perf_counter_ns as now

from large import DEST
from run import SQL, clock, connect, script
from stress import stats

KEYS = [1 + (i * 7919) % 110000 for i in range(10001)]


def burst(clients, size, compact, keys=KEYS, expected=None, fast=False, executor=None):
    # All requests are ready at the same instant. No pre-serialized JSON.
    origin = []
    start = Barrier(len(clients), action=lambda: origin.append(now()), timeout=45)
    batches = iter(range(0, len(keys), size))

    def run(conn):
        cur = conn.cursor()
        timings = []
        start.wait()
        for offset in batches:
            t = now()
            ids = keys[offset : offset + size]
            if size == 1:
                cur.execute("EXEC dbo.C_TraQuyen %s", (ids[0],))
                row = cur.fetchone()
                assert row[0] == ids[0] and row[1] == ids[0] and row[-1] is None
            elif compact:
                if executor is not None:
                    payload = json.dumps(ids, separators=(",", ":"))
                    if fast:
                        cur.callproc("dbo.C_TraCongNhanh", (payload,))
                    else:
                        cur.callproc("dbo.C_TraQuyenLoat", (payload, 1))
                else:
                    cur.execute("EXEC dbo.C_TraQuyenLoat %s,1", (json.dumps(ids),))
                target = (
                    expected[offset : offset + size]
                    if expected is not None
                    else "1" * len(ids)
                )
                assert cur.fetchone()[0] == target
            else:
                cur.execute("EXEC dbo.C_TraQuyenLoat %s", (json.dumps(ids),))
                rows = sorted(cur.fetchall())
                assert len(rows) == len(ids)
                assert all(
                    i == pos and ghv == hv == ids[i] and reason is None
                    for pos, (i, ghv, hv, _, reason) in enumerate(rows)
                )
            timings.append((t, now(), len(ids)))
        return timings

    with (
        nullcontext(executor) if executor else ThreadPoolExecutor(len(clients))
    ) as pool:
        trace = [r for batch in pool.map(run, clients) for r in batch]
    assert sum(n for _, _, n in trace) == len(keys)
    return {
        "pool": len(clients),
        "compact": compact,
        "fast": fast,
        "batch_size": size,
        "calls": len(trace),
        "including_queue": stats(
            [(origin[0], b, None) for _, b, n in trace for _ in range(n)]
        ),
        "per_call": stats([(a, b, None) for a, b, _ in trace]),
    }


def main(db):
    if not re.fullmatch("FitLifeC_Lab_[a-f0-9]{10}", db) or not __debug__:
        raise ValueError("Requires a large.py lab and enabled assertions")
    results = []
    with ExitStack() as stack:
        clients = [stack.enter_context(connect(db)) for _ in range(16)]
        c = clients[0].cursor()
        script(c, SQL / "03_gate_c.sql")
        script(c, SQL / "05_access_c.sql")
        clock(c, "2026-12-15T19:00")
        for conn in clients:
            cur = conn.cursor()
            cur.execute(
                "EXEC dbo.C_TraQuyenLoat N'[1,5,120001,110001,132001,132002,1,null,999999]'"
            )
            rows = sorted(cur.fetchall())
            assert len(rows) == 9 and [x[-1] is None for x in rows] == [
                True,
                True,
                False,
                False,
                True,
                True,
                True,
                False,
                False,
            ]
            cur.execute(
                "EXEC dbo.C_TraQuyenLoat N'[1,5,120001,110001,132001,132002,1,null,999999]',1"
            )
            assert cur.fetchone()[0] == "110011100"
        for size, compact in [
            (1, False),
            (128, False),
            (512, False),
            (1024, False),
            (128, True),
            (512, True),
            (1024, True),
            (2048, True),
        ]:
            for _ in range(3):
                result = burst(clients, size, compact)
                print(result, flush=True)
                results.append(result)
        (DEST / "burst.json").write_text(json.dumps(results, indent=2) + "\n")


def workload(i):
    mixed = i % 2 == 1
    # 60% active Gym/Yoga, 20% valid vouchers, 20% expired/PT.
    keys = [1 + ((k + 1237 * i) % 110000) for k in KEYS]
    if mixed:
        for j in range(len(keys)):
            idx = j % 10
            if idx in (6, 7):
                keys[j] = 132001 + (j + 1237 * i) % 68000
            elif idx == 8:
                keys[j] = 110001 + (j + 1237 * i) % 10000
            elif idx == 9:
                keys[j] = 120001 + (j + 1237 * i) % 12000
    expected = "".join("1" if k <= 110000 or k > 132000 else "0" for k in keys)
    return mixed, keys, expected


def repeat(db):
    if not re.fullmatch("FitLifeC_Lab_[a-f0-9]{10}", db) or not __debug__:
        raise ValueError("Expected large.py lab and enabled assertions")
    results = []
    with ExitStack() as stack:
        clients = [stack.enter_context(connect(db)) for _ in range(16)]
        for i in range(20):
            mixed, keys, expected = workload(i)
            result = burst(clients, 1024, True, keys, expected)
            result.update(mixed=mixed, denied=expected.count("0"))
            print(i, result["including_queue"], flush=True)
            results.append(result)
    (DEST / "repeat.json").write_text(json.dumps(results, indent=2) + "\n")


if __name__ == "__main__":
    if "--repeat-only" not in sys.argv:
        main(sys.argv[1])
    repeat(sys.argv[1])
