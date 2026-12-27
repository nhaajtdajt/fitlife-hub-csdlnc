import json
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from statistics import median
from threading import Barrier
from time import perf_counter_ns

OUT = Path(__file__).resolve().parents[3] / "docs/gd2/c/img"
QUERIES = {
    "gate": "SELECT * FROM dbo.C_Quyen(1,'20261215')",
    "open": """SELECT MaCI FROM dbo.CHECK_IN WHERE MaGHV=1 AND ThoiGianRa IS NULL""",
    "slot": """SELECT ThoiGianBatDau FROM dbo.LICH_HEN_PT WHERE MaNV=1
          AND NgayTap='20261212' AND TrangThai<>1""",
    "member": """SELECT MaLH FROM dbo.LICH_HEN_PT WHERE MaGHV=10001
          AND NgayTap='20261212' AND TrangThai<>1""",
    "due": """SELECT TOP(1) MaLH,MaGHV FROM dbo.LICH_HEN_PT WHERE TrangThai=0 AND NgayTap<='20261215'
          ORDER BY NgayTap,ThoiGianBatDau,MaLH""",
    "month": """SELECT COUNT_BIG(*) FROM dbo.CHECK_IN WHERE MaCN=1
          AND ThoiGianVao>=CAST('20261101' AS datetime2(3))
          AND ThoiGianVao<CAST('20261201' AS datetime2(3)) OPTION(RECOMPILE)""",
}


def measure(c, phase, queries=QUERIES, out=OUT):
    c.execute(
        "UPDATE STATISTICS dbo.CHECK_IN WITH FULLSCAN; UPDATE STATISTICS dbo.LICH_HEN_PT WITH FULLSCAN"
    )
    results = {}
    for name, sql in queries.items():
        c.execute(sql)
        data = sorted(c.fetchall())
        c.execute("SET STATISTICS XML ON; SET STATISTICS IO ON; SET STATISTICS TIME ON")
        samples = []
        for _ in range(5):
            c.execute(sql)
            assert sorted(c.fetchall()) == data
            assert c.nextset()
            xml = c.fetchone()[0]
            root = ET.fromstring(xml)
            timer = root.find(".//{*}QueryTimeStats")
            reads = sum(
                int(x.get("ActualLogicalReads", 0))
                for x in root.iterfind(".//{*}RunTimeCountersPerThread")
            )
            samples.append(
                [reads, int(timer.get("CpuTime")), int(timer.get("ElapsedTime"))]
            )
        c.execute(
            "SET STATISTICS XML OFF; SET STATISTICS IO OFF; SET STATISTICS TIME OFF"
        )
        (out / f"{phase}-{name}.sqlplan").write_text(xml)
        results[name] = {"rows": data, "samples": samples}
        print(phase, name, [median(x) for x in zip(*samples)])
    return results


def load(connect, workers=16, count=40):
    start = Barrier(workers, timeout=45)

    def worker(i):
        with connect() as conn:
            c = conn.cursor()
            c.execute("EXEC dbo.C_TraQuyen 1")
            c.fetchall()
            start.wait()
            times = []
            for j in range(count):
                a = perf_counter_ns()
                c.execute("EXEC dbo.C_TraQuyen %s", (1 + i * count + j,))
                assert c.fetchone()[-1] is None
                times.append((a, perf_counter_ns()))
            return times

    with ThreadPoolExecutor(workers) as pool:
        spans = [item for batch in pool.map(worker, range(workers)) for item in batch]
    ms = sorted((b - a) / 1e6 for a, b in spans)
    peak = active = 0
    for _, delta in sorted([(a, 1) for a, b in spans] + [(b, -1) for a, b in spans]):
        active += delta
        peak = max(active, peak)
    return {
        "workers": workers,
        "peak_client": peak,
        "requests": len(ms),
        "errors": 0,
        "p50": median(ms),
        "p95": ms[int(len(ms) * 0.95) - 1],
        "max": max(ms),
        "over_or_equal_50": sum(t >= 50 for t in ms),
    }


def bench(c, connect, script, sql, here):
    script(c, here / "seed.sql")
    c.execute("DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS")
    assert not c.description or not c.fetchall()
    c.execute(
        "SELECT (SELECT COUNT(*) FROM dbo.CHECK_IN),(SELECT COUNT(*) FROM dbo.LICH_HEN_PT),(SELECT COUNT(*) FROM dbo.DANH_GIA_HLV)"
    )
    counts = c.fetchone()
    assert counts == (70100, 70000, 70000)
    # Test DB only. No business writes while the protective index is absent.
    c.execute(
        "INSERT dbo.LICH_HEN_PT(MaGHV,MaNV,MaCN,NgayTap,ThoiGianBatDau) VALUES(10001,1,1,'20261215','08:00')"
    )
    c.execute("DROP INDEX UX_C_PT ON dbo.LICH_HEN_PT")
    before = measure(c, "before")
    c.execute(
        "CREATE UNIQUE INDEX UX_C_PT ON dbo.LICH_HEN_PT(MaNV,NgayTap,ThoiGianBatDau) WHERE TrangThai<>1"
    )
    counts = (counts[0], counts[1] + 1, counts[2])
    script(c, sql / "02_indexes_c.sql")
    script(c, sql / "02_indexes_c.sql")
    after = measure(c, "after")
    assert all(before[k]["rows"] == after[k]["rows"] for k in before)
    print(
        "month partitions",
        ET.parse(OUT / "after-month.sqlplan").find(".//{*}PartitionsAccessed").attrib,
    )
    assert (
        ET.parse(OUT / "after-month.sqlplan")
        .find(".//{*}PartitionsAccessed")
        .get("PartitionCount")
        == "1"
    )
    c.execute(
        "SELECT $PARTITION.pf_C_Thang(ThoiGianVao), COUNT(*) FROM dbo.CHECK_IN GROUP BY $PARTITION.pf_C_Thang(ThoiGianVao)"
    )
    parts = c.fetchall()
    assert len(parts) == 3, parts
    c.execute("SELECT CAST(SERVERPROPERTY('ProductVersion') AS varchar(50))")
    result = {
        "version": c.fetchone()[0],
        "counts": counts,
        "partitions": parts,
        "before": before,
        "after": after,
        "load": load(connect),
    }
    print("PASS", result["load"])
    (OUT / "metrics.json").write_text(json.dumps(result, indent=2, default=str) + "\n")
