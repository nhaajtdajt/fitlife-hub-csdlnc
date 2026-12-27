"""Run #75 using C, PR #85 at a pinned commit and minimal A/B fixtures."""

import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from uuid import uuid4

from run import CONTAINER, HERE, SQL, connect, docker

REF = "636e209"
key = uuid4().hex
db = "TestCD_" + key
remote = "/tmp/" + db


def source(name):
    return subprocess.check_output(
        ["git", "show", REF + ":sql/" + name], cwd=SQL, text=True
    )


def test(folder):
    a, b = (HERE / "fixture.sql").read_text().split("CREATE TABLE dbo.HOI_VIEN", 1)
    (folder / "01_tables_a.sql").write_text(
        a
        + "CREATE TABLE dbo.HOA_HONG_CHI_NHANH(MaHHCN int PRIMARY KEY, MaCN int REFERENCES dbo.CHI_NHANH);\nGO\n"
    )
    (folder / "01_tables_b.sql").write_text(
        "CREATE TABLE dbo.HOI_VIEN"
        + b
        + """
ALTER TABLE dbo.HANG_MUC_CUNG_CAP ADD TenSanPham nvarchar(150),Gia bigint,DangKinhDoanh bit;
GO
"""
    )
    (folder / "01_tables_d.sql").write_text(source("01_tables_d.sql"))
    for name in ["01_tables_c.sql", "create_tables.sql"]:
        (folder / name).write_bytes((SQL / name).read_bytes())
    docker("cp", str(folder), CONTAINER + ":" + remote + "/sql")
    print(
        docker(
            "exec",
            "-w",
            remote,
            CONTAINER,
            "sh",
            "-c",
            'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" /opt/mssql-tools18/bin/sqlcmd -S localhost -C -U sa -b -d '
            + db
            + " -i sql/create_tables.sql",
        )
    )
    with connect(db) as con:
        c = con.cursor()
        c.execute("SELECT COUNT(*) FROM sys.tables")
        assert c.fetchone()[0] == 13
        print("PASS sqlcmd: 13 tables, A/B fixtures, C + D", REF)
        from run import script

        script(c, SQL / "02_indexes_c.sql")
        script(c, SQL / "06_reporting_c.sql")
        for batch in source("03_reports_d.sql").split("\nGO\n"):
            if batch.strip():
                c.execute(batch)
        c.execute("""INSERT dbo.CHECK_IN(MaGHV,MaCN,ThoiGianVao,ThoiGianRa,ThietBiVao) VALUES
        (1,1,'20261130 23:50','20261201 00:01','A'),(2,1,'20261130 23:50','20261201 00:00','B');
        INSERT dbo.CHECK_IN(MaGHV,MaCN,ThoiGianVao,ThietBiVao)
        SELECT value,1,'20261201 01:00','C' FROM GENERATE_SERIES(1,101)""")
        script(c, SQL / "02_indexes_c.sql")
        c.execute("EXEC dbo.d_LapDay '20261201',1")
        rows = c.fetchall()
        assert (
            len(rows) == 24
            and rows[0][2] == 1
            and rows[1][2] == 101
            and rows[1][4] == 101
        ), rows
        print(
            "PASS D3: 24 hours, midnight = 1, 01:00 = 101%, excludes exit exactly at T"
        )
        c.execute("DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS")
        assert not c.description or not c.fetchall()


if __name__ == "__main__":
    with connect("master") as admin, TemporaryDirectory() as path:
        cur = admin.cursor()
        cur.execute("CREATE DATABASE " + db)
        try:
            docker("exec", CONTAINER, "mkdir", remote)
            folder = Path(path) / "sql"
            folder.mkdir(mode=0o755)
            test(folder)
        finally:
            cur.execute("DROP DATABASE " + db)
            docker("exec", "-u", "0", CONTAINER, "rm", "-rf", remote)


def compare_large(lab):
    """Run only the D3 definition in a rolled-back transaction in the existing lab."""
    import re

    if not re.fullmatch("FitLifeC_Lab_[a-f0-9]{10}", lab):
        raise ValueError("Expected lab database")
    proc = next(
        x
        for x in source("03_reports_d.sql").split("\nGO\n")
        if "CREATE OR ALTER PROCEDURE dbo.d_LapDay" in x
    )
    with connect(lab, timeout=300) as con:
        c = con.cursor()
        c.execute("BEGIN TRAN")
        try:
            c.execute(proc)
            c.execute("EXEC dbo.d_LapDay '20261215',1")
            report = c.fetchall()
            c.execute("EXEC dbo.C_HienDien 1,'20261215 19:00'")
            sessions = c.fetchall()
            assert len(report) == 24 and report[19][2] == len(sessions) == 833
            print("PASS C and D3 at 19:00, CN1", report[19])
        finally:
            c.execute("ROLLBACK")
