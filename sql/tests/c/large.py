"""Create a dedicated, inspectable lab. Never overwrite an existing DB."""

import json
import re
import sys
import xml.etree.ElementTree as ET
from uuid import uuid4

from bench import OUT, QUERIES, measure
from run import HERE, SQL, clock, connect, script


def create():
    db = "FitLifeC_Lab_" + uuid4().hex[:10]
    print(db, flush=True)
    with connect("master") as admin:
        cur = admin.cursor()
        cur.execute("CREATE DATABASE " + db)
        cur.execute(f"ALTER DATABASE {db} SET RECOVERY SIMPLE")
    with connect(db, timeout=1200) as conn:
        cur = conn.cursor()
        for path in [
            HERE / "fixture.sql",
            SQL / "01_tables_c.sql",
            SQL / "03_gate_c.sql",
            SQL / "04_pt_c.sql",
            SQL / "05_access_c.sql",
            HERE / "large.sql",
        ]:
            print(path.name, flush=True)
            script(cur, path)
        clock(cur, "2026-12-15T19:00")
        cur.execute("DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS")
        assert not cur.description or not cur.fetchall()
        print("PASS seed + FK", flush=True)
    return db


DEST = OUT / "large"
DEST.mkdir(exist_ok=True)
QUERIES_LARGE = {
    **QUERIES,
    "open": QUERIES["open"].replace("MaGHV=1 ", "MaGHV=30001 "),
    "member": QUERIES["member"].replace("MaGHV=10001", "MaGHV=120701"),
    "present": """SELECT COUNT_BIG(*) FROM dbo.CHECK_IN WHERE MaCN=1
        AND ThoiGianVao<=CAST('20261215 19:00' AS datetime2(3))
        AND (ThoiGianRa IS NULL OR ThoiGianRa>CAST('20261215 19:00' AS datetime2(3))) OPTION(RECOMPILE)""",
}


def validate(c):
    c.execute("""SELECT (SELECT COUNT(*) FROM dbo.HOI_VIEN),(SELECT COUNT(*) FROM dbo.GOI_HOI_VIEN),
        (SELECT COUNT(*) FROM dbo.CHECK_IN),(SELECT COUNT(*) FROM dbo.LICH_HEN_PT),
        (SELECT COUNT(*) FROM dbo.DANH_GIA_HLV),(SELECT COUNT(*) FROM dbo.CHECK_IN WHERE ThoiGianRa IS NULL)""")
    counts = c.fetchone()
    assert counts == (120000, 200000, 2000000, 260000, 100000, 10000), counts
    c.execute("""SELECT TrangThai,COUNT(*) FROM dbo.LICH_HEN_PT GROUP BY TrangThai""")
    status = dict(c.fetchall())
    c.execute("""SELECT TOP 1 l.MaLH FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=l.MaGHV
        WHERE l.NgayTap NOT BETWEEN g.NgayKichHoat AND g.NgayHetHan OR g.MaHM<>2
        OR NOT EXISTS (SELECT 1 FROM dbo.LICH_SU_CONG_TAC s WHERE s.MaNV=l.MaNV AND s.MaCN=l.MaCN
            AND s.NgayBatDau<=l.NgayTap AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=l.NgayTap))""")
    assert not c.fetchall()
    c.execute("""SELECT g.MaHV FROM dbo.LICH_HEN_PT l JOIN dbo.GOI_HOI_VIEN g ON g.MaGHV=l.MaGHV
        WHERE TrangThai<>1 GROUP BY g.MaHV,NgayTap,ThoiGianBatDau HAVING COUNT(*)>1""")
    assert not c.fetchall()
    c.execute("""SELECT g.MaGHV FROM dbo.GOI_HOI_VIEN g JOIN dbo.LICH_HEN_PT l ON l.MaGHV=g.MaGHV
        GROUP BY g.MaGHV,g.SoBuoiConLai HAVING g.SoBuoiConLai<SUM(IIF(TrangThai=0,1,0))
        OR g.SoBuoiConLai+SUM(IIF(TrangThai=2,1,0))<>24""")
    assert not c.fetchall()
    return counts, status


def plans(db):
    with connect(db, timeout=1200) as conn:
        c = conn.cursor()
        counts, status = validate(c)
        c.execute(
            "SELECT COUNT(*) FROM sys.partition_functions WHERE name='pf_C_Thang'"
        )
        if c.fetchone()[0]:
            raise ValueError("Use a fresh lab for the baseline")
        # The missing index exists only within this connection's transaction.
        c.execute("BEGIN TRAN; DROP INDEX UX_C_PT ON dbo.LICH_HEN_PT")
        try:
            before = measure(c, "before", QUERIES_LARGE, DEST)
        finally:
            c.execute("ROLLBACK")
        script(c, SQL / "02_indexes_c.sql")
        print("Partitioned")
        middle = measure(
            c, "partition", {k: QUERIES_LARGE[k] for k in ("month", "present")}, DEST
        )
        script(c, SQL / "06_reporting_c.sql")
        after = measure(c, "after", QUERIES_LARGE, DEST)
        assert all(before[k]["rows"] == after[k]["rows"] for k in before)
        assert all(v["rows"] == after[k]["rows"] for k, v in middle.items())
        assert all(v["rows"] for v in before.values())
        c.execute("""SELECT CONVERT(char(7),ThoiGianVao,126),$PARTITION.pf_C_Thang(ThoiGianVao), COUNT(*)
            FROM dbo.CHECK_IN GROUP BY CONVERT(char(7),ThoiGianVao,126),$PARTITION.pf_C_Thang(ThoiGianVao)
            ORDER BY 1""")
        parts = c.fetchall()
        assert len({x[1] for x in parts}) == len(parts) == 4
        hit = {}
        for phase in ("partition", "after"):
            tree = ET.parse(DEST / f"{phase}-month.sqlplan")
            hit[phase] = [x.attrib for x in tree.iterfind(".//{*}PartitionRange")]
        print(parts, hit)
        c.execute(
            "SELECT CAST(SERVERPROPERTY('ProductVersion') AS varchar(50)),cpu_count,physical_memory_kb FROM sys.dm_os_sys_info"
        )
        data = {
            "counts": counts,
            "status": status,
            "months": parts,
            "month_plan": hit,
            "config": c.fetchone(),
            "before": before,
            "partition": middle,
            "after": after,
        }
        (DEST / "metrics.json").write_text(
            json.dumps(data, indent=2, default=str) + "\n"
        )


if __name__ == "__main__":
    db = sys.argv[1] if len(sys.argv) > 1 else create()
    assert re.fullmatch("FitLifeC_Lab_[a-f0-9]{10}", db)
    plans(db)
