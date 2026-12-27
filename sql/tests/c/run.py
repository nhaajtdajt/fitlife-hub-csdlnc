"""Run only against a dedicated local SQL Server container. Never reuse a DB."""

import os
import re
import subprocess
import uuid
from pathlib import Path

import pymssql

HERE = Path(__file__).resolve().parent
SQL = HERE.parents[1]
DB = "TestC_" + uuid.uuid4().hex
CONTAINER = os.getenv("C_CONTAINER", "fitlife-c-test")


def docker(*args):
    return subprocess.check_output(["docker", *args], text=True).strip()


PORT = int(docker("port", CONTAINER, "1433/tcp").split(":")[-1])
PASSWORD = docker("exec", CONTAINER, "printenv", "MSSQL_SA_PASSWORD")


def connect(database=DB, timeout=90):
    conn = pymssql.connect(
        "127.0.0.1",
        "sa",
        PASSWORD,
        database=database,
        port=PORT,
        autocommit=True,
        login_timeout=45,
        timeout=timeout,
    )
    conn.cursor().execute(
        "SET ANSI_DEFAULTS ON; SET IMPLICIT_TRANSACTIONS OFF; SET ARITHABORT ON; "
        "SET NUMERIC_ROUNDABORT OFF; SET CONCAT_NULL_YIELDS_NULL ON; SET NOCOUNT ON;"
    )
    return conn


def script(cur, path):
    for batch in re.split(r"(?im)^GO\s*$", path.read_text()):
        if batch.strip():
            cur.execute(batch)
            while cur.nextset():
                pass


def clock(cur, value):
    cur.execute(
        "ALTER FUNCTION dbo.C_Now() RETURNS datetime2(3) AS BEGIN RETURN CAST('%s' AS datetime2(3)); END"
        % (value + ":00" if len(value) == 16 else value)
    )


def main(benchmark):
    with connect("master") as server:
        master = server.cursor()
        master.execute("CREATE DATABASE " + DB)
        try:
            with connect() as conn:
                c = conn.cursor()
                script(c, HERE / "fixture.sql")
                for name in ["01_tables_c.sql", "03_gate_c.sql", "04_pt_c.sql"]:
                    script(c, SQL / name)
                clock(c, "2026-12-15T08:00")
                if benchmark:
                    from bench import bench

                    bench(c, connect, script, SQL, HERE)
                    return
                script(c, SQL / "02_indexes_c.sql")
                script(c, SQL / "05_access_c.sql")
                script(c, SQL / "06_reporting_c.sql")
                script(c, SQL / "07_gate_fast_c.sql")
                from check import check, integration

                check(c, connect, clock)
                script(c, SQL / "jobs_c.sql")
                integration(c, connect)
        finally:
            master.execute(
                f"ALTER DATABASE {DB} SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE {DB}"
            )


if __name__ == "__main__":
    main(False)
    main(True)
