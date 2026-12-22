# Issue #55 — Kết quả kiểm thử chức năng

SQL Server 2022 Express 16.0.1000.6; CSDL riêng `FitLife_A55_Test_e37e8acf`.

Chạy `pwsh -File sql/tests/02_solutions_a.test.ps1` từ repo root. Mock C đúng sáu thuộc tính hợp đồng, không phải tích hợp C thật. Không benchmark. 67 ca trước review và 2 ca bổ sung (kết thúc D / D+7), tổng 69 PASS / 0 FAIL. Các ca lỗi có chủ đích đạt khi lỗi bị phát hiện và trạng thái đúng. Retry/lỗi vận hành dùng injection và delay giả lập; ca log thành công gọi procedure SQL thật qua connection harness, chưa kiểm tra TLS/account/task thực tế.

| # | Test | Expected | Actual | Result |
|---|---|---|---|---|
| 1 | A1 transfer and rate change | 5 rows; CN1 200000; CN2 420000; total 620000; 0 abnormal | 5;200000;420000;620000;0 | PASS |
| 2 | A1 ordinary branch | 2 sessions; 200000 | 2;200000 | PASS |
| 3 | A1 missing rate | 5 rows; abnormal 2; partial 320000; incomplete | 5;2;320000;Chưa đầy đủ - kết quả một phần | PASS |
| 4 | A1 overlapping rate | 5 rows; abnormal 1; partial 470000; incomplete | 5;1;470000;Chưa đầy đủ - kết quả một phần | PASS |
| 5 | A1 cross-branch history overlap | 5 rows; abnormal 1; partial 470000; incomplete | 5;1;470000;Chưa đầy đủ - kết quả một phần | PASS |
| 6 | A1 missing history | 5 rows; abnormal 3; partial 200000; incomplete | 5;3;200000;Chưa đầy đủ - kết quả một phần | PASS |
| 7 | A1 wrong branch | 5 rows; abnormal 1; partial 500000; incomplete | 5;1;500000;Chưa đầy đủ - kết quả một phần | PASS |
| 8 | A1 all abnormal | 5 abnormal; money NULL; incomplete | 5;;Chưa đầy đủ - kết quả một phần | PASS |
| 9 | A1 empty report | 0 groups | 0 | PASS |
| 10 | A1 overdue 2026-10-27T17:59:59 | count 0; provisional True | 0;True | PASS |
| 11 | A1 overdue 2026-10-27T18:00:00 | count 1; provisional True | 1;True | PASS |
| 12 | A1 overdue 2026-10-27T18:30:00 | count 1; provisional True | 1;True | PASS |
| 13 | A1 overdue 2026-10-27T19:00:00 | count 1; provisional True | 1;True | PASS |
| 14 | A1 overdue 2026-10-28T00:00:00 | count 1; provisional True | 1;True | PASS |
| 15 | A1 closed month no pending | 0; provisional False | 0;False | PASS |
| 16 | A2 prerequisites | PT; target2; one open interval; zero conflicts | PT;2;1;0 | PASS |
| 17 | A2 successful transfer | old ends15; new starts16 CN2; cache1 | 2026-10-15;2026-10-16;2;1 | PASS |
| 18 | A2 pending transfer | 2 rows; pending | 2;Chờ hiệu lực | PASS |
| 19 | A2 conflict rejects before writes | 507; one open interval | 507;1;1 | PASS |
| 20 | A2 rollback failed insert | error547; one original open interval | True;1;1 | PASS |
| 21 | A2 stale update | error51000 | True | PASS |
| 22 | A3 Oct15 equal | CN1 exists; both 101,102,103 | 1;101,102,103;101,102,103 | PASS |
| 23 | A3 stale cache detected | cache101,102,103; history103 | 101,102,103;103 | PASS |
| 24 | J proposal | 4 rows;101->2;102->NULL | 4;2; | PASS |
| 25 | J sync | 2 updated | 2 | PASS |
| 26 | J rerun | 0 updated | 0 | PASS |
| 27 | A3 after sync CN1 | both 103 | 103;103 | PASS |
| 28 | A3 after sync CN2 | both 101,104 | 101,104;101,104 | PASS |
| 29 | J overlap guard | NV101 count2; error;0 updated | 2;Chồng giai đoạn;0 | PASS |
| 30 | SP report | 620000;5 rows | 620000 | PASS |
| 31 | Index equivalence | identical details;620000 | True;620000 | PASS |
| 32 | SP missing rate | 320000;incomplete;5rows | 320000;True | PASS |
| 33 | SP overlapping rate | 470000;incomplete;5rows | 470000;True | PASS |
| 34 | SP transfer | CN2;D+1;cache1 | 2 | PASS |
| 35 | SP pending guard | 51205 | True | PASS |
| 36 | SP rollback | 547;one original open interval | True;1;1 | PASS |
| 37 | SP sync rerun | 2 then0 | 2;0 | PASS |
| 38 | SP sync overlap | 51302 | True | PASS |
| 39 | Two sessions lock exclusion | 51201 | True | PASS |
| 40 | Recheck committed booking | 51208 | True | PASS |
| 41 | Different PT application locks independent | RC>=0 | 0 | PASS |
| 42 | Same PT application lock blocked | -1 | -1 | PASS |
| 43 | Rollback releases PT lock | 1 | 1 | PASS |
| 44 | Commit releases PT lock | 1 | 1 | PASS |
| 45 | Role report execute ownership chain | 3 result sets | 3 | PASS |
| 46 | Role transfer execute ownership chain | CN2 | 2 | PASS |
| 47 | Role denies INSERT NHAN_VIEN | 229 | True | PASS |
| 48 | Role denies UPDATE NHAN_VIEN | 229 | True | PASS |
| 49 | Role denies DELETE NHAN_VIEN | 229 | True | PASS |
| 50 | Role denies INSERT LICH_SU_CONG_TAC | 229 | True | PASS |
| 51 | Role denies UPDATE LICH_SU_CONG_TAC | 229 | True | PASS |
| 52 | Role denies DELETE LICH_SU_CONG_TAC | 229 | True | PASS |
| 53 | Role denies INSERT HOA_HONG_CHI_NHANH | 229 | True | PASS |
| 54 | Role denies UPDATE HOA_HONG_CHI_NHANH | 229 | True | PASS |
| 55 | Role denies DELETE HOA_HONG_CHI_NHANH | 229 | True | PASS |
| 56 | Role denies INSERT CHI_NHANH | 229 | True | PASS |
| 57 | Role denies UPDATE CHI_NHANH | 229 | True | PASS |
| 58 | Role denies DELETE CHI_NHANH | 229 | True | PASS |
| 59 | Personnel role cannot run service sync | 229 | True | PASS |
| 60 | Sync role ownership chain | one status row | 1 | PASS |
| 61 | Sync role direct write denied | 229 | True | PASS |
| 62 | Clustered PK avoids redundant MaNV include | clusteredPK=1;explicit include=0 | 1;0 | PASS |
| 63 | Report consistent with concurrent rate commit | waited;header=detail=640000 | True;640000;640000 | PASS |
| 64 | Operations SQL success logged | Succeeded with Changed and time | Succeeded;2 | PASS |
| 65 | Operations three retries 60s each (simulated) | 4 calls;3 delays of60 | 4;60,60,60 | PASS |
| 66 | Operations data error not retried | one call;failed;51302 | 1;Failed;51302 | PASS |
| 67 | Operations retry exhaustion fails | 4 calls then failure | 4;True | PASS |
| 68 | Scheduled current end D+0 rejected unchanged | 51205 open-interval error; identical history/employee/bookings; no transaction | True;unchanged=True;tx=0/0 | PASS |
| 69 | Scheduled current end D+7 rejected unchanged | 51205 open-interval error; identical history/employee/bookings; no transaction | True;unchanged=True;tx=0/0 | PASS |
