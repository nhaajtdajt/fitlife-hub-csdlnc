$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Data
$root=Split-Path (Split-Path $PSScriptRoot)
$doc=Get-Content -Raw -Encoding utf8 "$root/docs/gd2/a/phan-tich-truy-van.md"
# Replace apostrophe marker with Markdown fence without embedding shell here-strings.
$pattern='(?s)'+[char]96+[char]96+[char]96+'sql\s*\r?\n(.*?)\r?\n'+[char]96+[char]96+[char]96
$q=@([regex]::Matches($doc,$pattern) | ForEach-Object {$_.Groups[1].Value})
if($q.Count -ne 15){throw "Expected 15 SQL blocks; got $($q.Count)"}
$db='FitLife_A55_Test_'+[guid]::NewGuid().ToString('N').Substring(0,8)
$c=[System.Data.SqlClient.SqlConnection]::new('Data Source=.\SQLEXPRESS;Initial Catalog=master;Integrated Security=True;Encrypt=False;TrustServerCertificate=True')
$c.Open()
function Cmd($s,$p=@{}){
 $x=$c.CreateCommand();$x.CommandText=$s;$x.CommandTimeout=30
 foreach($k in $p.Keys){$v=$p[$k];if($null -eq $v){$v=[DBNull]::Value};[void]$x.Parameters.AddWithValue('@'+$k,$v)}
 return $x
}
function E($s,$p=@{}){$x=Cmd $s $p;try{return $x.ExecuteNonQuery()}finally{$x.Dispose()}}
function Qry($s,$p=@{}){$x=Cmd $s $p;$a=[System.Data.SqlClient.SqlDataAdapter]::new($x);$d=[System.Data.DataSet]::new();try{[void]$a.Fill($d);return ,$d}finally{$a.Dispose();$x.Dispose()}}
$r=[System.Collections.Generic.List[object]]::new()
function Check($name,$expected,$actual,$ok){
 $r.Add([pscustomobject]@{Test=$name;Expected=$expected;Actual=$actual;Result=$(if($ok){'PASS'}else{'FAIL'})})
 if(-not $ok){throw "FAIL $name : $actual"}
}
[void](E "CREATE DATABASE [$db]")
$c.ChangeDatabase($db)
$v=(Qry "SELECT CONVERT(varchar(40),SERVERPROPERTY('ProductVersion')) AS Version,CONVERT(varchar(80),SERVERPROPERTY('Edition')) AS Edition").Tables[0].Rows[0]
[void](E (Get-Content -Raw -Encoding utf8 "$root/sql/01_tables_a.sql"))
[void](E @'
CREATE TABLE dbo.LICH_HEN_PT(
MaLH INT NOT NULL PRIMARY KEY,MaNV INT NOT NULL REFERENCES dbo.NHAN_VIEN(MaNV),
MaCN INT NOT NULL REFERENCES dbo.CHI_NHANH(MaCN),NgayTap DATE NOT NULL,
ThoiGianBatDau TIME(0) NOT NULL,TrangThai TINYINT NOT NULL CHECK(TrangThai IN(0,1,2)));
'@)
foreach($file in @('02_procs_a.sql','03_write_procs_a.sql','05_permissions_a.sql')) {
 foreach($batch in [regex]::Split((Get-Content -Raw -Encoding utf8 "$root/sql/$file"),'(?im)^GO\s*$')) {if($batch.Trim()){[void](E $batch)}}
}
$fixture=@'
DELETE dbo.LICH_HEN_PT;DELETE dbo.HOA_HONG_CHI_NHANH;DELETE dbo.LICH_SU_CONG_TAC;DELETE dbo.NHAN_VIEN;DELETE dbo.CHI_NHANH;
SET IDENTITY_INSERT dbo.CHI_NHANH ON;
INSERT dbo.CHI_NHANH(MaCN,TenCN,DiaChi,SDT,GioMoCua,GioDongCua,SucChua) VALUES
(1,N'CN1',N'Địa chỉ 1','0900000001','06:00','22:00',100),(2,N'CN2',N'Địa chỉ 2','0900000002','06:00','22:00',100),(3,N'CN3',N'Địa chỉ 3','0900000003','06:00','22:00',100);
SET IDENTITY_INSERT dbo.CHI_NHANH OFF;
SET IDENTITY_INSERT dbo.NHAN_VIEN ON;
INSERT dbo.NHAN_VIEN(MaNV,HoTen,SDT,ChucVu,MaCNHienTai,LuongCoBan) VALUES
(101,N'Nguyễn Minh An','0900000101',N'PT',1,12000000),(102,N'Trần Bình','0900000102',N'PT',1,12000000),(103,N'Lê Chi','0900000103',N'Lễ tân',1,8000000),(104,N'Phạm Dũng','0900000104',N'Nhân viên bán hàng',2,8000000);
SET IDENTITY_INSERT dbo.NHAN_VIEN OFF;
SET IDENTITY_INSERT dbo.LICH_SU_CONG_TAC ON;
INSERT dbo.LICH_SU_CONG_TAC(MaLSCT,MaNV,MaCN,NgayBatDau,NgayKetThuc) VALUES
(1001,101,1,'20260901','20261015'),(1002,101,2,'20261016',NULL),(1003,102,1,'20260901','20261015'),(1004,103,1,'20260901',NULL),(1005,104,2,'20260901',NULL);
SET IDENTITY_INSERT dbo.LICH_SU_CONG_TAC OFF;
SET IDENTITY_INSERT dbo.HOA_HONG_CHI_NHANH ON;
INSERT dbo.HOA_HONG_CHI_NHANH(MaHHCN,MaCN,NgayBatDau,NgayKetThuc,MucHoaHongMoiBuoi) VALUES
(201,1,'20260901',NULL,100000),(202,2,'20260901','20261020',120000),(203,2,'20261021',NULL,150000);
SET IDENTITY_INSERT dbo.HOA_HONG_CHI_NHANH OFF;
INSERT dbo.LICH_HEN_PT VALUES
(501,101,1,'20261010','18:00',2),(502,101,1,'20261015','18:00',2),
(503,101,2,'20261016','18:00',2),(504,101,2,'20261021','18:00',2),
(505,101,2,'20261025','18:00',2),(506,101,2,'20261026','18:00',1);
'@
$p=@{TuNgay=[datetime]'2026-10-01';DenNgay=[datetime]'2026-11-01';MaNV=101;MaCN=$null;ThoiDiem=[datetime]'2026-11-05T09:00:00';D=[datetime]'2026-10-15';D1=[datetime]'2026-10-16';MaCNDich=2;MaLSCT=1001;MaCNCu=1;NgayBatDauCu=[datetime]'2026-09-01'}
function Reset{[void](E $fixture)}
function Detail{return ,(Qry ($q[0]+[Environment]::NewLine+$q[1]) $p).Tables[0]}
function Report{return ,(Qry ($q[0]+[Environment]::NewLine+$q[2]) $p).Tables[0]}
function IDs($table){return (($table.Rows | ForEach-Object {$_.MaNV}) -join ',')}
$preTransfer=@'
DELETE dbo.LICH_HEN_PT WHERE NgayTap>='20261016';
DELETE dbo.LICH_SU_CONG_TAC WHERE MaNV=101 AND MaLSCT<>1001;
UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc=NULL WHERE MaLSCT=1001;
'@
try{
 Reset
 $d=Detail;$t=Report
 Check 'A1 transfer and rate change' '5 rows; CN1 200000; CN2 420000; total 620000; 0 abnormal' "$($d.Rows.Count);$($t.Rows[0].TienTuBuoiHopLe);$($t.Rows[1].TienTuBuoiHopLe);$($t.Rows[0].TienHopLeToanPhamVi);$($t.Rows[0].SoBatThuongToanBaoCao)" ($d.Rows.Count -eq 5 -and $t.Rows[0].TienTuBuoiHopLe -eq 200000 -and $t.Rows[1].TienTuBuoiHopLe -eq 420000 -and $t.Rows[0].TienHopLeToanPhamVi -eq 620000 -and $t.Rows[0].SoBatThuongToanBaoCao -eq 0)
 $p.MaCN=1;$t=Report
 Check 'A1 ordinary branch' '2 sessions; 200000' "$($t.Rows[0].SoBuoiHopLe);$($t.Rows[0].TienHopLeToanPhamVi)" ($t.Rows.Count -eq 1 -and $t.Rows[0].SoBuoiHopLe -eq 2 -and $t.Rows[0].TienHopLeToanPhamVi -eq 200000)
 $p.MaCN=$null
 $mutations=@(
 @('A1 missing rate','DELETE dbo.HOA_HONG_CHI_NHANH WHERE MaHHCN=203',2,320000),
 @('A1 overlapping rate',"INSERT dbo.HOA_HONG_CHI_NHANH(MaCN,NgayBatDau,NgayKetThuc,MucHoaHongMoiBuoi) VALUES(2,'20261022','20261027',200000)",1,470000),
 @('A1 cross-branch history overlap',"INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau,NgayKetThuc) VALUES(101,1,'20261020','20261022')",1,470000),
 @('A1 missing history','DELETE dbo.LICH_SU_CONG_TAC WHERE MaLSCT=1002',3,200000),
 @('A1 wrong branch','UPDATE dbo.LICH_HEN_PT SET MaCN=1 WHERE MaLH=503',1,500000)
 )
 foreach($case in $mutations){
  Reset;[void](E $case[1]);$d=Detail;$t=Report
  Check $case[0] "5 rows; abnormal $($case[2]); partial $($case[3]); incomplete" "$($d.Rows.Count);$($t.Rows[0].SoBatThuongToanBaoCao);$($t.Rows[0].TienHopLeToanPhamVi);$($t.Rows[0].TrangThaiDuLieu)" ($d.Rows.Count -eq 5 -and $t.Rows[0].SoBatThuongToanBaoCao -eq $case[2] -and $t.Rows[0].TienHopLeToanPhamVi -eq $case[3] -and $t.Rows[0].TrangThaiDuLieu -like 'Chưa đầy đủ*')
 }
 Reset;[void](E 'DELETE dbo.HOA_HONG_CHI_NHANH');$t=Report
 Check 'A1 all abnormal' '5 abnormal; money NULL; incomplete' "$($t.Rows[0].SoBatThuongToanBaoCao);$($t.Rows[0].TienHopLeToanPhamVi);$($t.Rows[0].TrangThaiDuLieu)" ($t.Rows[0].SoBatThuongToanBaoCao -eq 5 -and $t.Rows[0].TienHopLeToanPhamVi -is [DBNull] -and $t.Rows[0].TrangThaiDuLieu -like 'Chưa đầy đủ*')
 Reset;$p.MaCN=3;$t=Report
 Check 'A1 empty report' '0 groups' "$($t.Rows.Count)" ($t.Rows.Count -eq 0)
 $p.MaCN=$null
 [void](E "INSERT dbo.LICH_HEN_PT VALUES(508,101,2,'20261027','18:00',0)")
 foreach($clock in @('2026-10-27T17:59:59','2026-10-27T18:00:00','2026-10-27T18:30:00','2026-10-27T19:00:00','2026-10-28T00:00:00')){
  $p.ThoiDiem=[datetime]$clock;$a=(Qry $q[3] $p).Tables[0].Rows[0];$wanted=if($clock -eq '2026-10-27T17:59:59'){0}else{1}
  Check "A1 overdue $clock" "count $wanted; provisional True" "$($a.SoLichDaDatDaQuaGio);$($a.LaTamTinh)" ($a.SoLichDaDatDaQuaGio -eq $wanted -and $a.LaTamTinh -eq $true)
 }
 $p.ThoiDiem=[datetime]'2026-11-05T09:00:00';[void](E 'UPDATE dbo.LICH_HEN_PT SET TrangThai=2 WHERE MaLH=508')
 $a=(Qry $q[3] $p).Tables[0].Rows[0]
 Check 'A1 closed month no pending' '0; provisional False' "$($a.SoLichDaDatDaQuaGio);$($a.LaTamTinh)" ($a.SoLichDaDatDaQuaGio -eq 0 -and $a.LaTamTinh -eq $false)
 Reset;[void](E $preTransfer)
 $profile=Qry $q[4] $p;$hist=(Qry $q[5] $p).Tables[0];$conflict=(Qry $q[6] $p).Tables[0]
 Check 'A2 prerequisites' 'PT; target2; one open interval; zero conflicts' "$($profile.Tables[0].Rows[0].ChucVu);$($profile.Tables[1].Rows[0].MaCN);$($hist.Rows.Count);$($conflict.Rows.Count)" ($profile.Tables[0].Rows[0].ChucVu -eq 'PT' -and $profile.Tables[1].Rows[0].MaCN -eq 2 -and $hist.Rows.Count -eq 1 -and $hist.Rows[0].NgayKetThuc -is [DBNull] -and $conflict.Rows.Count -eq 0)
 [void](E 'BEGIN TRANSACTION');[void](E $q[7] $p);$created=(Qry $q[8] $p).Tables[0];[void](E 'COMMIT TRANSACTION')
 $after=Qry 'SELECT NgayKetThuc FROM dbo.LICH_SU_CONG_TAC WHERE MaLSCT=1001; SELECT MaCNHienTai FROM dbo.NHAN_VIEN WHERE MaNV=101'
 Check 'A2 successful transfer' 'old ends15; new starts16 CN2; cache1' "$($after.Tables[0].Rows[0].NgayKetThuc.ToString('yyyy-MM-dd'));$($created.Rows[0].NgayBatDau.ToString('yyyy-MM-dd'));$($created.Rows[0].MaCN);$($after.Tables[1].Rows[0].MaCNHienTai)" ($after.Tables[0].Rows[0].NgayKetThuc -eq [datetime]'2026-10-15' -and $created.Rows[0].NgayBatDau -eq [datetime]'2026-10-16' -and $created.Rows[0].MaCN -eq 2 -and $after.Tables[1].Rows[0].MaCNHienTai -eq 1)
 $hist=(Qry $q[5] $p).Tables[0]
 Check 'A2 pending transfer' '2 rows; pending' "$($hist.Rows.Count);$($hist.Rows[1].LoaiGiaiDoan)" ($hist.Rows.Count -eq 2 -and $hist.Rows[1].LoaiGiaiDoan -eq 'Chờ hiệu lực')
 Reset;[void](E $preTransfer);[void](E "INSERT dbo.LICH_HEN_PT VALUES(507,101,1,'20261017','18:00',0)")
 $conflict=(Qry $q[6] $p).Tables[0]
 $s=(Qry 'SELECT COUNT(*) AS N,MAX(CASE WHEN NgayKetThuc IS NULL THEN 1 ELSE 0 END) AS OpenEnd FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=101').Tables[0].Rows[0]
 Check 'A2 conflict rejects before writes' '507; one open interval' "$($conflict.Rows[0].MaLH);$($s.N);$($s.OpenEnd)" ($conflict.Rows.Count -eq 1 -and $conflict.Rows[0].MaLH -eq 507 -and $s.N -eq 1 -and $s.OpenEnd -eq 1)
 [void](E 'DELETE dbo.LICH_HEN_PT WHERE MaLH=507; BEGIN TRANSACTION')
 [void](E $q[7] $p);$bad=$p.Clone();$bad.MaCNDich=2147483647;$caught=$false
 try{[void](Qry $q[8] $bad)}catch [System.Data.SqlClient.SqlException]{if($_.Exception.Number -ne 547){throw};$caught=$true}
 [void](E 'IF XACT_STATE()<>0 ROLLBACK TRANSACTION')
 $s=(Qry 'SELECT COUNT(*) AS N,MAX(CASE WHEN NgayKetThuc IS NULL THEN 1 ELSE 0 END) AS OpenEnd FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=101').Tables[0].Rows[0]
 Check 'A2 rollback failed insert' 'error547; one original open interval' "$caught;$($s.N);$($s.OpenEnd)" ($caught -and $s.N -eq 1 -and $s.OpenEnd -eq 1)
 $bad=$p.Clone();$bad.MaLSCT=2147483647;$caught=$false
 try{[void](E $q[7] $bad)}catch [System.Data.SqlClient.SqlException]{if($_.Exception.Number -ne 51000){throw};$caught=$true}
 Check 'A2 stale update' 'error51000' "$caught" $caught
 Reset;$p.MaCN=1
 $branch=(Qry $q[9] $p).Tables[0];$cache=IDs (Qry $q[10] $p).Tables[0];$live=IDs (Qry $q[11] $p).Tables[0]
 Check 'A3 Oct15 equal' 'CN1 exists; both 101,102,103' "$($branch.Rows[0].MaCN);$cache;$live" ($branch.Rows[0].MaCN -eq 1 -and $cache -eq '101,102,103' -and $cache -eq $live)
 $p.D=[datetime]'2026-10-16';$live=IDs (Qry $q[11] $p).Tables[0]
 Check 'A3 stale cache detected' 'cache101,102,103; history103' "$cache;$live" ($cache -eq '101,102,103' -and $live -eq '103')
 $proposal=(Qry $q[13] $p).Tables[0]
 Check 'J proposal' '4 rows;101->2;102->NULL' "$($proposal.Rows.Count);$($proposal.Rows[0].MaCNDeXuat);$($proposal.Rows[1].MaCNDeXuat)" ($proposal.Rows.Count -eq 4 -and $proposal.Rows[0].MaCNDeXuat -eq 2 -and $proposal.Rows[1].MaCNDeXuat -is [DBNull])
 $u=E $q[14] $p;Check 'J sync' '2 updated' "$u" ($u -eq 2)
 $u=E $q[14] $p;Check 'J rerun' '0 updated' "$u" ($u -eq 0)
 foreach($b in @(1,2)){
  $p.MaCN=$b;$cache=IDs (Qry $q[10] $p).Tables[0];$live=IDs (Qry $q[11] $p).Tables[0];$wanted=if($b -eq 1){'103'}else{'101,104'}
  Check "A3 after sync CN$b" "both $wanted" "$cache;$live" ($cache -eq $wanted -and $cache -eq $live)
 }
 [void](E "INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau,NgayKetThuc) VALUES(101,1,'20261015','20261017')")
 $overlap=(Qry $q[12] $p).Tables[0];$proposal=(Qry $q[13] $p).Tables[0];$u=E $q[14] $p
 Check 'J overlap guard' 'NV101 count2; error;0 updated' "$($overlap.Rows[0].SoGiaiDoan);$($proposal.Rows[0].LoiDuLieu);$u" ($overlap.Rows.Count -eq 1 -and $overlap.Rows[0].MaNV -eq 101 -and $overlap.Rows[0].SoGiaiDoan -eq 2 -and $proposal.Rows[0].LoiDuLieu -eq 'Chồng giai đoạn' -and $u -eq 0)
Reset
 $before=Qry 'EXEC dbo.a_TinhHoaHong 2026,10,101'
 $p.MaCN=1;$listBefore=(Qry $q[10] $p).Tables[0];$p.MaCN=$null
 Check 'SP report' '620000;5 rows' "$($before.Tables[0].Rows[0].TienTuBuoiHopLe)" ($before.Tables[0].Rows[0].TienTuBuoiHopLe -eq 620000 -and $before.Tables[2].Rows.Count -eq 5)
 foreach($batch in [regex]::Split((Get-Content -Raw -Encoding utf8 "$root/sql/04_indexes_a.sql"),'(?im)^GO\s*$')){if($batch.Trim()){[void](E $batch)}}
 $after=Qry 'EXEC dbo.a_TinhHoaHong 2026,10,101'
 $p.MaCN=1;$listAfter=(Qry $q[10] $p).Tables[0];$p.MaCN=$null
 $same=($listBefore.Rows.Count -eq $listAfter.Rows.Count)
 for($j=0;$j -lt $listBefore.Rows.Count;$j++){foreach($col in $listBefore.Columns){if("$($listBefore.Rows[$j][$col.ColumnName])" -ne "$($listAfter.Rows[$j][$col.ColumnName])"){$same=$false}}}
 for($i=0;$i -lt 5;$i++){foreach($col in $before.Tables[2].Columns){if("$($before.Tables[2].Rows[$i][$col.ColumnName])" -ne "$($after.Tables[2].Rows[$i][$col.ColumnName])"){$same=$false}}}
 Check 'Index equivalence' 'identical details;620000' "$same;$($after.Tables[0].Rows[0].TienTuBuoiHopLe)" ($same -and $after.Tables[0].Rows[0].TienTuBuoiHopLe -eq 620000)
 foreach($case in @(@('SP missing rate','DELETE dbo.HOA_HONG_CHI_NHANH WHERE MaHHCN=203',320000),@('SP overlapping rate',"INSERT dbo.HOA_HONG_CHI_NHANH(MaCN,NgayBatDau,NgayKetThuc,MucHoaHongMoiBuoi) VALUES(2,'20261022','20261027',200000)",470000))){
 Reset;[void](E $case[1]);$a=Qry 'EXEC dbo.a_TinhHoaHong 2026,10,101'
 Check $case[0] "$($case[2]);incomplete;5rows" "$($a.Tables[0].Rows[0].TienTuBuoiHopLe);$($a.Tables[0].Rows[0].ChuaDayDu)" ($a.Tables[0].Rows[0].TienTuBuoiHopLe -eq $case[2] -and $a.Tables[0].Rows[0].ChuaDayDu -and $a.Tables[2].Rows.Count -eq 5)
 }
 Reset
 $current=@'
DECLARE @today DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
DELETE dbo.LICH_HEN_PT; DELETE dbo.LICH_SU_CONG_TAC WHERE MaLSCT=1002;
UPDATE dbo.LICH_SU_CONG_TAC SET NgayBatDau=DATEADD(day,-100,@today),NgayKetThuc=NULL;
UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc=DATEADD(day,-1,@today) WHERE MaNV=102;
'@
 [void](E $current)
 $a=Qry 'EXEC dbo.a_DieuChuyenPT 101,2'
 Check 'SP transfer' 'CN2;D+1;cache1' "$($a.Tables[0].Rows[0].MaCNMoi)" ($a.Tables[0].Rows[0].MaCNMoi -eq 2)
 $caught=$false;try{[void](Qry 'EXEC dbo.a_DieuChuyenPT 101,2')}catch [System.Data.SqlClient.SqlException]{$caught=$_.Exception.Number -eq 51205}
 Check 'SP pending guard' '51205' "$caught" $caught
 Reset;[void](E $current)
 [void](E "ALTER TABLE dbo.LICH_SU_CONG_TAC ADD CONSTRAINT CK_Test_InsertFail CHECK(MaNV<>101 OR NgayBatDau<CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'))")
 $caught=$false;try{[void](Qry 'EXEC dbo.a_DieuChuyenPT 101,2')}catch [System.Data.SqlClient.SqlException]{$caught=$_.Exception.Number -eq 547}
 $s=(Qry 'SELECT COUNT(*) AS N,MAX(CASE WHEN NgayKetThuc IS NULL THEN 1 ELSE 0 END) AS O FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=101').Tables[0].Rows[0]
 Check 'SP rollback' '547;one original open interval' "$caught;$($s.N);$($s.O)" ($caught -and $s.N -eq 1 -and $s.O -eq 1)
 [void](E 'ALTER TABLE dbo.LICH_SU_CONG_TAC DROP CONSTRAINT CK_Test_InsertFail;UPDATE dbo.NHAN_VIEN SET MaCNHienTai=2 WHERE MaNV=101')
 $a=Qry 'EXEC dbo.a_DongBoChiNhanh';$b=Qry 'EXEC dbo.a_DongBoChiNhanh'
 Check 'SP sync rerun' '2 then0' "$($a.Tables[0].Rows[0].SoDongThayDoi);$($b.Tables[0].Rows[0].SoDongThayDoi)" ($a.Tables[0].Rows[0].SoDongThayDoi -eq 2 -and $b.Tables[0].Rows[0].SoDongThayDoi -eq 0)
 [void](E "INSERT dbo.LICH_SU_CONG_TAC(MaNV,MaCN,NgayBatDau) SELECT 101,2,DATEADD(day,-1,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'))")
 $caught=$false;try{[void](Qry 'EXEC dbo.a_DongBoChiNhanh')}catch [System.Data.SqlClient.SqlException]{$caught=$_.Exception.Number -eq 51302}
 Check 'SP sync overlap' '51302' "$caught" $caught
 Reset;[void](E $current)
 $other=[System.Data.SqlClient.SqlConnection]::new($c.ConnectionString);$other.Open();$other.ChangeDatabase($db)
 try{
 $oc=$other.CreateCommand();$oc.CommandText="BEGIN TRAN;DECLARE @r int;EXEC @r=sys.sp_getapplock @Resource=N'FitLife:PT:101',@LockMode='Exclusive',@LockOwner='Transaction';INSERT dbo.LICH_HEN_PT SELECT 507,101,1,DATEADD(day,1,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time')),'18:00',0;";[void]$oc.ExecuteNonQuery()
 $caught=$false;try{[void](Qry 'EXEC dbo.a_DieuChuyenPT 101,2')}catch [System.Data.SqlClient.SqlException]{$caught=$_.Exception.Number -eq 51201}
 Check 'Two sessions lock exclusion' '51201' "$caught" $caught
 $oc.CommandText='COMMIT';[void]$oc.ExecuteNonQuery()
 $caught=$false;try{[void](Qry 'EXEC dbo.a_DieuChuyenPT 101,2')}catch [System.Data.SqlClient.SqlException]{$caught=$_.Exception.Number -eq 51208}
 Check 'Recheck committed booking' '51208' "$caught" $caught
 }finally{$other.Close();$other.Dispose()}

# New review cases; original 40 remain above.
 Reset;[void](E $current)
 $other=[System.Data.SqlClient.SqlConnection]::new($c.ConnectionString);$other.Open();$other.ChangeDatabase($db)
 try{
  $oc=$other.CreateCommand()
  $oc.CommandText="BEGIN TRAN;DECLARE @rc int;EXEC @rc=sys.sp_getapplock @Resource=N'FitLife:PT:101',@LockMode='Exclusive',@LockOwner='Transaction',@DbPrincipal='public',@LockTimeout=5000;"
  [void]$oc.ExecuteNonQuery()
  [void](E 'BEGIN TRAN')
  $test=(Qry "DECLARE @rc int;EXEC @rc=sys.sp_getapplock @Resource=N'FitLife:PT:102',@LockMode='Exclusive',@LockOwner='Transaction',@DbPrincipal='public',@LockTimeout=0;SELECT @rc AS RC;").Tables[0].Rows[0].RC
  Check 'Different PT application locks independent' 'RC>=0' "$test" ($test -ge 0)
  [void](E 'ROLLBACK')
  $test=(Qry "BEGIN TRAN;DECLARE @rc int;EXEC @rc=sys.sp_getapplock @Resource=N'FitLife:PT:101',@LockMode='Exclusive',@LockOwner='Transaction',@DbPrincipal='public',@LockTimeout=0;SELECT @rc AS RC;ROLLBACK;").Tables[0].Rows[0].RC
  Check 'Same PT application lock blocked' '-1' "$test" ($test -eq -1)
  $oc.CommandText='ROLLBACK';[void]$oc.ExecuteNonQuery()
  $test=(Qry "BEGIN TRAN;SELECT APPLOCK_TEST('public','FitLife:PT:101','Exclusive','Transaction') AS Available;ROLLBACK;").Tables[0].Rows[0].Available
  Check 'Rollback releases PT lock' '1' "$test" ($test -eq 1)
  $oc.CommandText="BEGIN TRAN;DECLARE @rc int;EXEC @rc=sys.sp_getapplock @Resource=N'FitLife:PT:101',@LockMode='Exclusive',@LockOwner='Transaction',@DbPrincipal='public';COMMIT;";[void]$oc.ExecuteNonQuery()
  $test=(Qry "BEGIN TRAN;SELECT APPLOCK_TEST('public','FitLife:PT:101','Exclusive','Transaction') AS Available;ROLLBACK;").Tables[0].Rows[0].Available
  Check 'Commit releases PT lock' '1' "$test" ($test -eq 1)
 }finally{$other.Close();$other.Dispose()}
 # Permission tests run as contained test principals, not as dbo.
 [void](E "CREATE USER a55_person_test WITHOUT LOGIN;ALTER ROLE a_personnel_operator ADD MEMBER a55_person_test;CREATE USER a55_sync_test WITHOUT LOGIN;ALTER ROLE a_sync_operator ADD MEMBER a55_sync_test;")
 [void](E "EXECUTE AS USER='a55_person_test'")
 try{
  $a=Qry 'EXEC dbo.a_TinhHoaHong 2026,10,101'
  Check 'Role report execute ownership chain' '3 result sets' "$($a.Tables.Count)" ($a.Tables.Count -eq 3)
  $a=Qry 'EXEC dbo.a_DieuChuyenPT 101,2'
  Check 'Role transfer execute ownership chain' 'CN2' "$($a.Tables[0].Rows[0].MaCNMoi)" ($a.Tables[0].Rows[0].MaCNMoi -eq 2)
  foreach($table in @('NHAN_VIEN','LICH_SU_CONG_TAC','HOA_HONG_CHI_NHANH','CHI_NHANH')){
   foreach($op in @('INSERT','UPDATE','DELETE')){
    $sql=switch($op){'INSERT'{"INSERT dbo.$table DEFAULT VALUES"} 'UPDATE'{"UPDATE dbo.$table SET $(if($table -eq 'NHAN_VIEN'){'HoTen=HoTen'}elseif($table -eq 'CHI_NHANH'){'TenCN=TenCN'}else{'NgayBatDau=NgayBatDau'}) WHERE 1=0"} 'DELETE'{"DELETE dbo.$table WHERE 1=0"}}
    $caught=$false;try{[void](E $sql)}catch [System.Data.SqlClient.SqlException]{$caught=$_.Exception.Number -eq 229}
    Check "Role denies $op $table" '229' "$caught" $caught
   }
  }
  $caught=$false;try{[void](Qry 'EXEC dbo.a_DongBoChiNhanh')}catch [System.Data.SqlClient.SqlException]{$caught=$_.Exception.Number -eq 229}
  Check 'Personnel role cannot run service sync' '229' "$caught" $caught
 }finally{[void](E 'REVERT')}
 [void](E "EXECUTE AS USER='a55_sync_test'")
 try{
  $a=Qry 'EXEC dbo.a_DongBoChiNhanh'
  Check 'Sync role ownership chain' 'one status row' "$($a.Tables[0].Rows.Count)" ($a.Tables[0].Rows.Count -eq 1)
  $caught=$false;try{[void](E 'UPDATE dbo.NHAN_VIEN SET HoTen=HoTen WHERE 1=0')}catch [System.Data.SqlClient.SqlException]{$caught=$_.Exception.Number -eq 229}
  Check 'Sync role direct write denied' '229' "$caught" $caught
 }finally{[void](E 'REVERT')}
 $idx=(Qry "SELECT COUNT(*) AS N FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.NHAN_VIEN') AND type=1 AND is_primary_key=1;SELECT COUNT(*) AS N FROM sys.index_columns ic JOIN sys.columns c ON ic.object_id=c.object_id AND ic.column_id=c.column_id JOIN sys.indexes i ON ic.object_id=i.object_id AND ic.index_id=i.index_id WHERE i.name='IX_A_NHAN_VIEN_ChiNhanh' AND c.name='MaNV' AND ic.is_included_column=1;").Tables
 Check 'Clustered PK avoids redundant MaNV include' 'clusteredPK=1;explicit include=0' "$($idx[0].Rows[0].N);$($idx[1].Rows[0].N)" ($idx[0].Rows[0].N -eq 1 -and $idx[1].Rows[0].N -eq 0)
 Reset
 $other=[System.Data.SqlClient.SqlConnection]::new($c.ConnectionString);$other.Open();$other.ChangeDatabase($db)
 try{
  $oc=$other.CreateCommand();$oc.CommandText='BEGIN TRAN;UPDATE dbo.HOA_HONG_CHI_NHANH SET MucHoaHongMoiBuoi=110000 WHERE MaHHCN=201';[void]$oc.ExecuteNonQuery()
  $async=$c.CreateCommand();$async.CommandText='EXEC dbo.a_TinhHoaHong 2026,10,101';$async.CommandTimeout=20
  $task=$async.ExecuteReaderAsync()
  Start-Sleep -Milliseconds 200
  $waited=-not $task.IsCompleted
  $oc.CommandText='COMMIT';[void]$oc.ExecuteNonQuery()
  $reader=$task.GetAwaiter().GetResult()
  $header=[System.Data.DataTable]::new();$header.Load($reader)
  $summary=[System.Data.DataTable]::new();$summary.Load($reader)
  $detail=[System.Data.DataTable]::new();$detail.Load($reader)
  $total=0L;foreach($row in $detail.Rows){$total += [long]$row.TienHopLe}
  Check 'Report consistent with concurrent rate commit' 'waited;header=detail=640000' "$waited;$($header.Rows[0].TienTuBuoiHopLe);$total" ($waited -and $header.Rows[0].TienTuBuoiHopLe -eq 640000 -and $total -eq 640000 -and $summary.Rows.Count -eq 2)
  $reader.Dispose();$async.Dispose()
 }finally{$other.Close();$other.Dispose()}
 # Operation tests use actual SQL for a successful call and injected failures only for retry timing.
 . "$root/sql/ops/Invoke-AChiNhanhSync.ps1" -FunctionsOnly
 $opsLog=Join-Path $env:TEMP ('a55-ops-'+[guid]::NewGuid().ToString('N')+'.jsonl')
 $realCall={param($instance,$catalog) $a=Qry 'EXEC dbo.a_DongBoChiNhanh';[pscustomobject]@{Date=$a.Tables[0].Rows[0].NgayDongBo.ToString('yyyy-MM-dd');Changed=$a.Tables[0].Rows[0].SoDongThayDoi}}
 $a=Invoke-AChiNhanhSync -Server '.\SQLEXPRESS' -Database $db -LogPath $opsLog -SqlCall $realCall
 $lines=@(Get-Content -LiteralPath $opsLog | ForEach-Object{$_ | ConvertFrom-Json})
 Check 'Operations SQL success logged' 'Succeeded with Changed and time' "$($lines[-1].Status);$($lines[-1].Changed)" ($lines[-1].Status -eq 'Succeeded' -and $null -ne $lines[-1].Changed -and $lines[-1].FinishedUtc)
 $script:tries=0;$script:delays=[System.Collections.Generic.List[int]]::new()
 $retryCall={param($i,$d) $script:tries++;if($script:tries -lt 4){$ex=[Exception]::new('temporary lock failure');$ex.Data['SqlNumber']=51301;throw $ex};[pscustomobject]@{Date='2026-12-22';Changed=0}}
 $a=Invoke-AChiNhanhSync -Server test -Database test -LogPath $opsLog -SqlCall $retryCall -Delay {param($n) $script:delays.Add($n)}
 Check 'Operations three retries 60s each (simulated)' '4 calls;3 delays of60' "$script:tries;$($script:delays -join ',')" ($script:tries -eq 4 -and ($script:delays -join ',') -eq '60,60,60')
 $script:tries=0
 $failedCall={param($i,$d) $script:tries++;$ex=[Exception]::new('bad history');$ex.Data['SqlNumber']=51302;throw $ex}
 $caught=$false;try{[void](Invoke-AChiNhanhSync -Server test -Database test -LogPath $opsLog -SqlCall $failedCall -Delay {param($n) throw 'must not retry'})}catch{$caught=$true}
 $lines=@(Get-Content -LiteralPath $opsLog | ForEach-Object{$_ | ConvertFrom-Json})
 Check 'Operations data error not retried' 'one call;failed;51302' "$script:tries;$($lines[-1].Status);$($lines[-1].ErrorNumber)" ($caught -and $script:tries -eq 1 -and $lines[-1].Status -eq 'Failed' -and $lines[-1].ErrorNumber -eq 51302)
 $script:tries=0
 $exhaust={param($i,$d) $script:tries++;$ex=[Exception]::new('timeout');$ex.Data['SqlNumber']=-2;throw $ex}
 $caught=$false;try{[void](Invoke-AChiNhanhSync -Server test -Database test -LogPath $opsLog -SqlCall $exhaust -Delay {param($n) })}catch{$caught=$true}
 Check 'Operations retry exhaustion fails' '4 calls then failure' "$script:tries;$caught" ($caught -and $script:tries -eq 4)

# Review #89: one current interval with a scheduled end is not transferable.
 foreach($days in @(0,7)){
  Reset;[void](E $current)
  [void](E "UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc=DATEADD(day,$days,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time')) WHERE MaLSCT=1001")
  $stateSql='SELECT * FROM dbo.LICH_SU_CONG_TAC ORDER BY MaLSCT;SELECT * FROM dbo.NHAN_VIEN ORDER BY MaNV;SELECT * FROM dbo.LICH_HEN_PT ORDER BY MaLH;'
  $beforeState=(Qry $stateSql).GetXml()
  $caught=$false;$message=''
  try{[void](Qry 'EXEC dbo.a_DieuChuyenPT 101,2')}
  catch [System.Data.SqlClient.SqlException]{$message=$_.Exception.Message;$caught=$_.Exception.Number -eq 51205 -and $message -like '*must be open*'}
  $afterState=(Qry $stateSql).GetXml()
  $tx=(Qry 'SELECT @@TRANCOUNT AS C,XACT_STATE() AS S').Tables[0].Rows[0]
  Check "Scheduled current end D+$days rejected unchanged" '51205 open-interval error; identical history/employee/bookings; no transaction' "$caught;unchanged=$($beforeState -eq $afterState);tx=$($tx.C)/$($tx.S)" ($caught -and $beforeState -eq $afterState -and $tx.C -eq 0 -and $tx.S -eq 0)
 }

}finally{
 try{[void](E 'IF XACT_STATE()<>0 ROLLBACK TRANSACTION')}catch{}
 $out=[pscustomobject]@{Database=$db;Server='.\SQLEXPRESS';Version=$v.Version;Edition=$v.Edition;Results=@($r.ToArray())}
 $out | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath "$env:TEMP/fitlife-a55-results.json" -Encoding utf8
 $c.Close();$c.Dispose()
 $out | ConvertTo-Json -Depth 6
}
