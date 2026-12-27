from concurrent.futures import ThreadPoolExecutor
from threading import Barrier

import pymssql


def rows(c, sql):
    c.execute(sql)
    return c.fetchall() if c.description else []


def reject(c, sql, code):
    try:
        rows(c, sql)
    except pymssql.Error as exc:
        assert exc.args[0] == code, (sql, exc)
    else:
        raise AssertionError(sql)


def race(connect, a, b, code):
    start = Barrier(2, timeout=15)

    def worker(query):
        with connect() as conn:
            start.wait()
            try:
                return 0, rows(conn.cursor(), query)
            except pymssql.Error as exc:
                return exc.args[0], []

    with ThreadPoolExecutor(2) as pool:
        result = list(pool.map(worker, [a, b]))
    assert sorted(r[0] for r in result) == [0, code], result
    print("PASS", " ".join(a.split())[:65], "/", " ".join(b.split())[:65], result)


def check(c, connect, clock):
    clock(c, "2026-12-15T08:00")
    q = lambda sql: rows(c, sql)
    fail = lambda sql, code: reject(c, sql, code)
    q("CREATE USER c_user WITHOUT LOGIN; ALTER ROLE C_Operator ADD MEMBER c_user")
    q("EXECUTE AS USER='c_user'")
    fail("DELETE dbo.LICH_HEN_PT", 229)
    fail("EXEC dbo.C_TraQuyenLoat N'{}'", 51005)
    assert q("EXEC dbo.C_TraQuyenLoat N'[1,10001,20004,20005,1,null]',1") == [
        ("100110",)
    ]
    assert q("EXEC dbo.C_TraCongNhanh N'[1,10001,20004,20005,1,null]'") == [("100110",)]
    fail("EXEC dbo.C_TraCongNhanh N'{}'", 51005)
    print("PASS mixed batch, duplicates, invalid keys")
    fail("EXEC dbo.C_HoanThanh", 229)
    fail("EXEC dbo.C_Vao 10001,1,N'Gate'", 51001)
    fail("EXEC dbo.C_Vao 20004,1,N'Gate'", 51001)
    fail("EXEC dbo.C_Vao 20005,99,N'Gate'", 547)
    assert q("EXEC dbo.C_TraQuyen 20005")[0][2] == 1
    q("EXEC dbo.C_Vao 1,1,N'Gate'")
    q("EXEC dbo.C_Vao 20005,2,N'Spa'")
    q("REVERT")
    clock(c, "2026-12-15T08:01")
    assert q("EXEC dbo.C_Ra 20004,N'Exit'") == [(2,)]
    assert q("EXEC dbo.C_Ra 20004,N'Exit'") == [(0,)]
    assert q("SELECT ThietBiRa FROM dbo.CHECK_IN ORDER BY MaCI") == [(None,), ("Exit",)]
    scan = "EXEC dbo.C_Vao 20003,1,N'Gate'"
    race(connect, scan, scan, 51001)
    assert q("SELECT COUNT(*) FROM dbo.CHECK_IN WHERE MaGHV=20003") == [(1,)]
    assert q("EXEC dbo.C_TraQuyen 20003")[0][2] == 0
    print("PASS gate eligibility, rollback, multi-package exit, permissions")
    clock(c, "2026-12-15T08:00")
    assert len(q("EXEC dbo.C_LichTrong 1,'20261215',1")) == 13
    fail("EXEC dbo.C_Dat 1,1,2,'20261215','10:00'", 51012)
    fail("EXEC dbo.C_Dat 1,1,1,'20261215','22:00'", 51012)
    fail("EXEC dbo.C_Dat 1,1,1,'20261215','10:30'", 51012)
    fail("EXEC dbo.C_Dat 1,1,1,'20261215','08:00'", 51015)
    lh, goi = q("EXEC dbo.C_Dat 1,1,1,'20261215','10:00'")[0]
    assert goi == 20001
    fail(f"EXEC dbo.C_Huy 2,{lh}", 51017)
    q(f"EXEC dbo.C_Huy 1,{lh}")
    lh, goi = q("EXEC dbo.C_Dat 1,1,1,'20261215','10:00'")[0]
    assert goi == 20001
    fail(f"EXEC dbo.C_DanhGia 1,{lh},5", 51019)
    clock(c, "2026-12-15T08:00:00.001")
    fail(f"EXEC dbo.C_Huy 1,{lh}", 51017)
    race(
        connect,
        "EXEC dbo.C_Dat 4,2,1,'20261216','10:00'",
        "EXEC dbo.C_Dat 5,2,1,'20261216','10:00'",
        51016,
    )
    race(
        connect,
        "EXEC dbo.C_Dat 2,3,1,'20261216','11:00'",
        "EXEC dbo.C_Dat 2,4,1,'20261216','11:00'",
        51013,
    )
    race(
        connect,
        "EXEC dbo.C_Dat 3,3,1,'20261216','12:00'",
        "EXEC dbo.C_Dat 3,4,1,'20261216','13:00'",
        51014,
    )
    assert q("SELECT COUNT(*) FROM dbo.LICH_HEN_PT WHERE NgayTap='20261216'") == [(3,)]
    clock(c, "2026-12-15T10:00")
    q("UPDATE dbo.GOI_HOI_VIEN SET SoBuoiConLai=0 WHERE MaGHV=20001")
    assert q("EXEC dbo.C_HoanThanh") == [(0, 0, 1)]
    assert q(f"SELECT TrangThai FROM dbo.LICH_HEN_PT WHERE MaLH={lh}") == [(0,)]
    q("UPDATE dbo.GOI_HOI_VIEN SET SoBuoiConLai=1 WHERE MaGHV=20001")
    assert q("EXEC dbo.C_HoanThanh") == [(1, 0, 0)]
    assert q("EXEC dbo.C_HoanThanh") == [(0, 0, 0)]
    assert q("SELECT SoBuoiConLai FROM dbo.GOI_HOI_VIEN WHERE MaGHV=20001") == [(0,)]
    fail(f"EXEC dbo.C_DanhGia 2,{lh},4", 51019)
    fail(f"EXEC dbo.C_DanhGia 1,{lh},6", 547)
    q(f"EXEC dbo.C_DanhGia 1,{lh},5")
    fail(f"EXEC dbo.C_DanhGia 1,{lh},5", 2627)
    assert q("EXEC dbo.C_HieuSuat 1,'20261215','20261215'")[0][-1] == 5
    assert len(q("EXEC dbo.C_LichSu '20261215','20261215',1")) == 3
    clock(c, "2026-12-16T00:00")
    assert q("EXEC dbo.C_DongNgay 1,'20261215'") == [(1,)]
    assert q("EXEC dbo.C_DongNgay 1,'20261215'") == [(0,)]
    assert len(q("EXEC dbo.C_HienDien 1,'20261215 21:59'")) == 1
    assert not q("EXEC dbo.C_HienDien 1,'20261215 22:00'")
    clock(c, "2026-12-16T08:00")
    q("EXEC dbo.C_Vao 1,1,N'Gate'")
    clock(c, "2026-12-18T09:00")
    assert q("EXEC dbo.C_DongPhienQuaHan") == [(1,)]
    assert q("EXEC dbo.C_DongPhienQuaHan") == [(0,)]
    assert q("SELECT COUNT(*) FROM dbo.CHECK_IN WHERE ThoiGianRa='20261216 22:00'") == [
        (1,)
    ]
    q(
        "INSERT dbo.LICH_HEN_PT(MaGHV,MaNV,MaCN,NgayTap,ThoiGianBatDau) VALUES(10002,2,1,'20261111','10:00')"
    )
    assert q("EXEC dbo.C_HoanThanh") == [(3, 1, 0)]
    print("PASS booking, cancellation boundary, jobs, ratings, history, occupancy")


def integration(c, connect):
    # A fixture takes the same lock before a transfer. Transfer cannot strand a booking.
    transfer = """
        SET XACT_ABORT ON;
        BEGIN TRAN;
        DECLARE @id int;
        SELECT @id=MaNV FROM dbo.NHAN_VIEN WITH(UPDLOCK,HOLDLOCK) WHERE MaNV=6;
        IF EXISTS(SELECT 1 FROM dbo.LICH_HEN_PT WHERE MaNV=6 AND TrangThai=0 AND NgayTap>='20261219')
            THROW 51012,N'Lịch vướng',1;
        UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc='20261218' WHERE MaNV=6;
        INSERT dbo.LICH_SU_CONG_TAC VALUES(6,2,'20261219',NULL);
        COMMIT;
    """
    race(connect, transfer, "EXEC dbo.C_Dat 7,6,1,'20261219','10:00'", 51012)
    assert not rows(
        c,
        """SELECT l.MaLH FROM dbo.LICH_HEN_PT l WHERE MaNV=6 AND NOT EXISTS(
        SELECT 1 FROM dbo.LICH_SU_CONG_TAC s WHERE s.MaNV=l.MaNV AND s.MaCN=l.MaCN
        AND s.NgayBatDau<=l.NgayTap AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=l.NgayTap))""",
    )
    # Cross-month interval: a lower bound at midnight would lose the first session.
    rows(
        c,
        """INSERT dbo.CHECK_IN(MaGHV,MaCN,ThoiGianVao,ThoiGianRa,ThietBiVao) VALUES
        (1,1,'20261130 23:50','20261201 00:01','A'),(2,1,'20261130 23:50','20261201 00:00','B')""",
    )
    assert len(rows(c, "EXEC dbo.C_HienDien 1,'20261201 00:00'")) == 1

    # Destructive negative control is last, only in the throwaway test database.
    def insert(member):
        return f"""INSERT dbo.LICH_HEN_PT(MaGHV,MaNV,MaCN,NgayTap,ThoiGianBatDau)
                  VALUES({member},10,1,'20261220','12:00')"""

    race(connect, insert(10010), insert(10011), 2601)
    rows(
        c, "DELETE dbo.LICH_HEN_PT WHERE MaNV=10; DROP INDEX UX_C_PT ON dbo.LICH_HEN_PT"
    )
    race(connect, insert(10010), insert(10011), 0)
    assert rows(c, "SELECT COUNT(*) FROM dbo.LICH_HEN_PT WHERE MaNV=10") == [(2,)]
    print("PASS transfer contract, month boundary, UX_C_PT negative control")
