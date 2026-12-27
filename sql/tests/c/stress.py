"""Closed-loop SQL workload, only on the isolated large.py lab."""

import json
import math
import re
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack
from threading import Barrier, Event
from time import perf_counter_ns as now
from uuid import uuid4

import pymssql

from large import DEST, validate
from run import connect


def stats(records):
    ms = sorted((b - a) / 1e6 for a, b, err in records if not err)
    errors = Counter(err for a, b, err in records if err)

    def pct(p):
        return round(ms[math.ceil(p * len(ms)) - 1], 3) if ms else None

    return {
        "requests": len(records),
        "errors": sum(errors.values()),
        "codes": dict(errors),
        "error_pct": round(100 * sum(errors.values()) / len(records), 4),
        "p50": pct(0.50),
        "p95": pct(0.95),
        "p99": pct(0.99),
        "max": pct(1),
        "ge50": sum(x >= 50 for x in ms),
    }


def sample(db, stop, ready):
    counts = []
    with connect(db) as conn:
        c = conn.cursor()
        ready.set()
        while not stop.is_set():
            c.execute("""SELECT COUNT(*) FROM sys.dm_exec_requests r JOIN sys.dm_exec_sessions s
                ON s.session_id=r.session_id WHERE s.is_user_process=1 AND r.session_id<>@@SPID
                AND r.database_id=DB_ID()""")
            counts.append(c.fetchone()[0])
            stop.wait(0.01)
    return {"samples": len(counts), "peak_sampled_sql": max(counts, default=0)}


def exercise(db, connections, operation, ticket_base, seconds=0):
    n = len(connections)
    count = max(16, 1024 // n)
    tag = "Lab-" + uuid4().hex
    start_time = []
    start = Barrier(n, timeout=90, action=lambda: start_time.append(now()))
    stop, ready = Event(), Event()

    def worker(i):
        c = connections[i].cursor()
        trace = []
        start.wait()
        j = 0
        while now() < start_time[0] + seconds * 10**9 if seconds else j < count:
            k = j * n + i
            # Positive IDs, spread reads across 110k active Gym/Yoga packages.
            key = (k * 7919) % 110000 + 1
            if operation == "lookup":
                sql, args = "EXEC dbo.C_TraQuyen %s", (key,)
            else:
                if operation == "ticket":
                    key = ticket_base + k
                sql, args = "EXEC dbo.C_Vao %s,%s,%s", (key, 1 + k % 12, tag)
            error = None
            t = now()
            try:
                c.execute(sql, args)
                row = c.fetchone()
                if not row or (
                    operation == "lookup" and (row[0] != key or row[-1] is not None)
                ):
                    error = "unexpected_result"
            except pymssql.Error as exc:
                error = str(exc.args[0])[:40]
            trace.append((t, now(), error))
            j += 1
        return trace

    with ThreadPoolExecutor(n + 1) as pool:
        monitor = pool.submit(sample, db, stop, ready)
        if not ready.wait(50):
            monitor.result()
        try:
            traces = [r for batch in pool.map(worker, range(n)) for r in batch]
        finally:
            stop.set()
    elapsed = (max(b for _, b, _ in traces) - start_time[0]) / 1e9
    peak = active = 0
    for _, delta in sorted(
        [(t, 1) for t, _, _ in traces] + [(t, -1) for _, t, _ in traces]
    ):
        active += delta
        peak = max(peak, active)
    result = dict(
        op=operation,
        clients=n,
        peak_client=peak,
        **monitor.result(),
        **stats(traces),
        seconds=round(elapsed, 3),
        per_s=round(len(traces) / elapsed, 1),
    )
    if seconds:
        result["windows"] = [
            stats([r for r in traces if s <= (r[0] - start_time[0]) / 1e9 < s + 10])
            for s in range(0, seconds, 10)
        ]
    return result, tag


def reconcile(c, report, tag, ticket_base):
    # Verify committed effects before undoing only the rows tagged by this run.
    if report["op"] == "lookup":
        return
    c.execute(
        "SELECT COUNT(*) FROM dbo.CHECK_IN WHERE ThietBiVao=%s AND ThoiGianRa IS NULL",
        (tag,),
    )
    committed = c.fetchone()[0]
    report["committed"] = committed
    assert committed == report["requests"] - report["errors"], report
    c.execute("SET XACT_ABORT ON; BEGIN TRAN")
    if report["op"] == "ticket":
        c.execute(
            """SELECT COUNT(DISTINCT ci.MaGHV) FROM dbo.CHECK_IN ci
            JOIN dbo.GOI_HOI_VIEN g ON ci.MaGHV=g.MaGHV
            WHERE ci.ThietBiVao=%s AND g.SoBuoiConLai=0 AND g.MaGHV BETWEEN %s AND %s""",
            (tag, ticket_base, ticket_base + report["requests"] - 1),
        )
        assert c.fetchone()[0] == committed
        c.execute(
            """UPDATE g SET SoBuoiConLai=1 FROM dbo.GOI_HOI_VIEN g
            JOIN dbo.CHECK_IN ci ON ci.MaGHV=g.MaGHV WHERE ci.ThietBiVao=%s""",
            (tag,),
        )
        report["tickets_debited"] = committed
    c.execute("DELETE dbo.CHECK_IN WHERE ThietBiVao=%s; COMMIT", (tag,))


def main(db):
    if not re.fullmatch("FitLifeC_Lab_[a-f0-9]{10}", db) or not __debug__:
        raise ValueError("Requires an isolated large.py lab and enabled assertions")
    reports = []
    with connect(db, timeout=300) as admin, ExitStack() as stack:
        c = admin.cursor()
        validate(c)
        c.execute(
            "SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN WHERE MaGHV>132000 AND SoBuoiConLai=1"
        )
        assert c.fetchone()[0] == 68000
        clients = []

        def login(_):
            conn = connect(db)
            cur = conn.cursor()
            cur.execute("EXEC dbo.C_TraQuyen 1")
            cur.fetchall()
            return conn

        for n in (16, 32, 64, 128, 256):
            with ThreadPoolExecutor(8) as pool:
                for conn in pool.map(login, range(n - len(clients))):
                    clients.append(stack.enter_context(conn))
            for op in ("lookup", "entry", "ticket"):
                result, tag = exercise(db, clients, op, 132001)
                reconcile(c, result, tag, 132001)
                print(result, flush=True)
                reports.append(result)
                (DEST / "load.json").write_text(json.dumps(reports, indent=2) + "\n")
        result, tag = exercise(db, clients[:32], "entry", 0, seconds=60)
        reconcile(c, result, tag, 0)
        print(result, flush=True)
        reports.append(result)
        validate(c)
        c.execute(
            "SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN WHERE MaGHV>132000 AND SoBuoiConLai=1"
        )
        assert c.fetchone()[0] == 68000
        (DEST / "load.json").write_text(json.dumps(reports, indent=2) + "\n")
        print("PASS: committed writes and restored seed")


if __name__ == "__main__":
    main(sys.argv[1])
