# Product procedures are unmodified in this fixture. Only NT24 test provider delays.
$provider=(Invoke-TestSql -Read "SELECT OBJECT_DEFINITION(OBJECT_ID(N'dbo.nt24_AuthorizeA')) AS D;").Tables[0].Rows[0].D
$provider=[regex]::Replace($provider,'(?i)\bCREATE(?:\s+OR\s+ALTER)?\s+PROCEDURE','ALTER PROCEDURE')
$provider=$provider.Replace(' SET NOCOUNT ON;'," SET NOCOUNT ON;`n IF TRY_CONVERT(INT,SESSION_CONTEXT(N'R94Pause'))=1 AND @Operation IN(N'Employee.UpdateInfo',N'Salary.Schedule',N'Employee.Retire') WAITFOR DELAY '00:00:01';`n IF TRY_CONVERT(INT,SESSION_CONTEXT(N'R94MigratePause'))=1 AND @Operation=N'Salary.Migrate' AND @@TRANCOUNT>0 WAITFOR DELAY '00:00:01';")
Invoke-TestSql $provider
$script:R94Concurrency=[System.Collections.Generic.List[object]]::new()
function New-R94Connection {
 $b=[System.Data.SqlClient.SqlConnectionStringBuilder]::new($builder.ConnectionString);$b['Initial Catalog']=$db
 $c=[System.Data.SqlClient.SqlConnection]::new($b.ConnectionString);$c.Open();return $c
}
function End-R94Command($Command,$Pending){
 try{[void]$Command.EndExecuteNonQuery($Pending);return 0}catch{
  $e=$_.Exception;while($e.InnerException){$e=$e.InnerException}
  if($e -is [System.Data.SqlClient.SqlException]){return [int]$e.Number};throw
 }
}
function Run-R94Pair($Name,$Sql1,$Sql2,$Resource,$Expected2=0,[switch]$Independent){
 $one=New-R94Connection;$two=New-R94Connection;$first=$null;$second=$null
 try{
  $first=$one.CreateCommand();$second=$two.CreateCommand();$first.CommandTimeout=20;$second.CommandTimeout=20
  $first.CommandText=$Sql1;$second.CommandText=$Sql2
  $sp1=$one.CreateCommand();$sp1.CommandText='SELECT @@SPID';$id1=$sp1.ExecuteScalar();$sp1.Dispose()
  $sp2=$two.CreateCommand();$sp2.CommandText='SELECT @@SPID';$id2=$sp2.ExecuteScalar();$sp2.Dispose()
  $p1=$first.BeginExecuteNonQuery();$held=$false
  for($i=0;$i -lt 100;$i++){
   if((Invoke-TestSql -Read "BEGIN TRAN;SELECT APPLOCK_TEST('public',N'$Resource','Exclusive','Transaction') AS Free;COMMIT;").Tables[0].Rows[0].Free -eq 0){$held=$true;break}
   Start-Sleep -Milliseconds 10
  }
  if(-not $held){throw "First operation did not hold $Resource"}
  $p2=$second.BeginExecuteNonQuery()
  if($Independent){Start-Sleep -Milliseconds 250;$finishedEarly=$p2.IsCompleted}else{$finishedEarly=$null}
  $code1=End-R94Command $first $p1;$code2=End-R94Command $second $p2
  $transactions=(Invoke-TestSql -Read "SELECT SUM(open_transaction_count) AS N FROM sys.dm_exec_sessions WHERE session_id IN($id1,$id2);").Tables[0].Rows[0].N
  $script:R94Concurrency.Add([pscustomobject]@{Test=$Name;FirstError=$code1;SecondError=$code2;OpenTransactions=$transactions;IndependentFinishedEarly=$finishedEarly})
  Assert-HistoryCheck $Name "0;$Expected2;0" "$code1;$code2;$transactions"
  if($Independent){Assert-HistoryCheck "$Name no unnecessary cross-employee serialization" 'True' $finishedEarly}
 }finally{
  if($first){$first.Dispose()};if($second){$second.Dispose()};$one.Dispose();$two.Dispose()
 }
}
$writer="EXEC sys.sp_set_session_context N'UserId',2;EXEC sys.sp_set_session_context N'R94Pause',1;EXEC dbo.a_CapNhatThongTinNhanVien 101,N'R94 writer','TEST-R94';"
$sync="EXEC sys.sp_set_session_context N'UserId',6;EXEC dbo.a_DongBoLuongHienTai;"
$migrate="EXEC sys.sp_set_session_context N'UserId',6;DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');EXEC dbo.a_KhoiTaoLichSuLuong @D;"
for($attempt=1;$attempt -le 3;$attempt++){
 Run-R94Pair "R02 sync vs employee writer trial $attempt" $writer $sync 'FitLife:PT:101'
 Assert-HistoryCheck "R02 sync writer trial $attempt persisted" 'R94 writer' (Invoke-TestSql -Read 'SELECT HoTen FROM dbo.NHAN_VIEN WHERE MaNV=101;').Tables[0].Rows[0].HoTen
 Run-R94Pair "R02 migration vs employee writer trial $attempt" $writer $migrate 'FitLife:PT:101'
 Assert-HistoryCheck "R02 migration writer trial $attempt persisted" 'R94 writer' (Invoke-TestSql -Read 'SELECT HoTen FROM dbo.NHAN_VIEN WHERE MaNV=101;').Tables[0].Rows[0].HoTen
}
# Two batches overlap while one holds locks during a real UPDATE (test-only delay trigger).
Invoke-TestSql @'
CREATE TRIGGER dbo.A35_TEST_BatchDelay ON dbo.NHAN_VIEN AFTER UPDATE
AS IF TRY_CONVERT(INT,SESSION_CONTEXT(N'R94BatchPause'))=1 WAITFOR DELAY '00:00:01';
'@
try{
 Invoke-TestSql 'UPDATE dbo.NHAN_VIEN SET LuongCoBan=1 WHERE MaNV=102;'
 Run-R94Pair 'R02 two batches sync and migration' ("EXEC sys.sp_set_session_context N'R94BatchPause',1;"+$sync) $migrate 'FitLife:PT:101'
}finally{Invoke-TestSql 'DROP TRIGGER dbo.A35_TEST_BatchDelay;'}
Run-R94Pair 'R02 two migrations idempotent concurrently' ("EXEC sys.sp_set_session_context N'R94MigratePause',1;"+$migrate) $migrate 'FitLife:PT:101'
$writer2="EXEC sys.sp_set_session_context N'UserId',3;EXEC dbo.a_CapNhatThongTinNhanVien 101,N'R94 second','TEST-R94';"
Run-R94Pair 'R02 two writers same employee' $writer $writer2 'FitLife:PT:101'
Assert-HistoryCheck 'R02 same employee second writer persisted' 'R94 second' (Invoke-TestSql -Read 'SELECT HoTen FROM dbo.NHAN_VIEN WHERE MaNV=101;').Tables[0].Rows[0].HoTen
$writerOther="EXEC sys.sp_set_session_context N'UserId',3;EXEC dbo.a_CapNhatThongTinNhanVien 102,N'R94 other','TEST-R94';"
Run-R94Pair 'R02 two writers different employees' $writer $writerOther 'FitLife:PT:101' -Independent
Assert-HistoryCheck 'R02 different employee writers both persisted' 'R94 writer;R94 other' (Invoke-TestSql -Read "SELECT CONCAT((SELECT HoTen FROM dbo.NHAN_VIEN WHERE MaNV=101),';',(SELECT HoTen FROM dbo.NHAN_VIEN WHERE MaNV=102)) AS S;").Tables[0].Rows[0].S
Run-R94Pair 'R02 branch sync and employee writer keep legacy protocol' $writer 'EXEC dbo.a_DongBoChiNhanh;' 'FitLife:PT:101'
Invoke-TestSql "CREATE TRIGGER dbo.A35_TEST_TransferPause ON dbo.LICH_SU_CONG_TAC AFTER UPDATE AS IF TRY_CONVERT(INT,SESSION_CONTEXT(N'R94LegacyPause'))=1 WAITFOR DELAY '00:00:01';"
try{
 Run-R94Pair 'R02 legacy PT transfer and salary sync' "EXEC sys.sp_set_session_context N'R94LegacyPause',1;EXEC dbo.a_DieuChuyenPT 102,1;" $sync 'FitLife:PT:102'
}finally{Invoke-TestSql 'DROP TRIGGER dbo.A35_TEST_TransferPause;'}
Assert-HistoryCheck 'R02 batch and transfer preserve salary cache and D+1 history' '0;1;1' (Invoke-TestSql -Read @'
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
SELECT CONCAT((SELECT COUNT(*) FROM dbo.NHAN_VIEN n JOIN dbo.LICH_SU_LUONG s ON n.MaNV=s.MaNV
 AND s.NgayBatDau<=@D AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=@D) WHERE n.LuongCoBan<>s.MucLuong),';',
 (SELECT COUNT(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=102 AND MaCN=1 AND NgayBatDau=DATEADD(day,1,@D) AND NgayKetThuc IS NULL),';',
 (SELECT COUNT(*) FROM dbo.A_LUONG_CHUYEN_DOI)) AS S;
'@).Tables[0].Rows[0].S

# Employee-set revalidation: reception commits after discovery, before app locks finish.
foreach($batchKind in @('Salary.Sync','Salary.Migrate')){
 $holder=New-R94Connection;$batch=New-R94Connection;$h=$holder.CreateCommand();$b=$batch.CreateCommand()
 try{
  $h.CommandText="BEGIN TRAN;DECLARE @rc INT;EXEC @rc=sys.sp_getapplock @Resource=N'FitLife:PT:101',@LockMode='Exclusive',@LockOwner='Transaction',@DbPrincipal='public';";[void]$h.ExecuteNonQuery()
  $b.CommandText=if($batchKind -eq 'Salary.Sync'){$sync}else{$migrate};$b.CommandTimeout=15
  $sid=$batch.CreateCommand();$sid.CommandText='SELECT @@SPID';$id=$sid.ExecuteScalar();$sid.Dispose()
  $pending=$b.BeginExecuteNonQuery();$waiting=$false
  for($i=0;$i -lt 150;$i++){
   $state=Invoke-TestSql -Read "SELECT COUNT(*) AS N FROM sys.dm_exec_requests WHERE session_id=$id AND wait_resource LIKE 'APPLICATION:%';"
   if($state.Tables[0].Rows[0].N -eq 1){$waiting=$true;break};Start-Sleep -Milliseconds 10
  }
  if(-not $waiting){throw 'Batch did not wait after discovery.'}
  Invoke-TestSql "EXEC sys.sp_set_session_context N'UserId',2;EXEC dbo.a_TiepNhanNhanVien N'R94 $batchKind reception','TEST-R94',N'PT',10000000,1;"
  $h.CommandText='ROLLBACK;';[void]$h.ExecuteNonQuery()
  $code=End-R94Command $b $pending
  Assert-HistoryCheck "R02 $batchKind revalidates employee set after reception" '52003' $code
  Invoke-TestSql $(if($batchKind -eq 'Salary.Sync'){$sync}else{$migrate})
  $valid=(Invoke-TestSql -Read "SELECT COUNT(*) AS N FROM dbo.NHAN_VIEN n WHERE NOT EXISTS(SELECT 1 FROM dbo.LICH_SU_LUONG s WHERE s.MaNV=n.MaNV AND s.NgayBatDau<=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time') AND (s.NgayKetThuc IS NULL OR s.NgayKetThuc>=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time')));").Tables[0].Rows[0].N
  Assert-HistoryCheck "R02 $batchKind retry includes newly received employee" '0' $valid
 }finally{
  try{$h.CommandText='IF XACT_STATE()<>0 ROLLBACK;';[void]$h.ExecuteNonQuery()}catch{}
  $h.Dispose();$b.Dispose();$holder.Dispose();$batch.Dispose()
 }
}

# Both orders of salary scheduling and retirement use the same per-NV app lock.
for($trial=1;$trial -le 3;$trial++){
 foreach($salaryFirst in @($true,$false)){
  $name="R94 race $trial $salaryFirst"
  Invoke-TestSql "EXEC sys.sp_set_session_context N'UserId',2;EXEC dbo.a_TiepNhanNhanVien N'$name','TEST-R94',N'PT',10000000,1;"
  $id=(Invoke-TestSql -Read "SELECT MaNV FROM dbo.NHAN_VIEN WHERE HoTen=N'$name';").Tables[0].Rows[0].MaNV
  $salary="DECLARE @D DATE=DATEADD(day,5,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'));EXEC dbo.a_LenLichLuong $id,11000000,@D;"
  $retire="EXEC dbo.a_NghiViecNhanVien $id;"
  $first="EXEC sys.sp_set_session_context N'UserId',2;EXEC sys.sp_set_session_context N'R94Pause',1;"+$(if($salaryFirst){$salary}else{$retire})
  $second="EXEC sys.sp_set_session_context N'UserId',3;"+$(if($salaryFirst){$retire}else{$salary})
  Run-R94Pair "R06 salary first=$salaryFirst trial $trial" $first $second "FitLife:PT:$id" $(if($salaryFirst){52119}else{52118})
  $final=(Invoke-TestSql -Read "SELECT CONCAT((SELECT COUNT(*) FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=$id AND NgayKetThuc IS NULL),';',(SELECT COUNT(*) FROM dbo.LICH_SU_LUONG WHERE MaNV=$id AND NgayBatDau>CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'))) AS S;").Tables[0].Rows[0].S
  Assert-HistoryCheck "R06 salary first=$salaryFirst trial $trial final state" $(if($salaryFirst){'1;1'}else{'0;0'}) $final
 }
}
$script:R94Concurrency | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $env:TEMP 'fitlife-a94-concurrency.json') -Encoding utf8
