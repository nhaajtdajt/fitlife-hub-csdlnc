# Dot-sourced by 04_admin_a.test.ps1 inside its isolated DB.
function Assert-HistoryCheck($Name,$Expected,$Actual){
 $cmd=$connection.CreateCommand()
 $cmd.CommandText='EXEC dbo.a35_Assert @Test,@Expected,@Actual;'
 [void]$cmd.Parameters.AddWithValue('@Test',$Name)
 [void]$cmd.Parameters.AddWithValue('@Expected',[string]$Expected)
 [void]$cmd.Parameters.AddWithValue('@Actual',[string]$Actual)
 try{[void]$cmd.ExecuteNonQuery()}finally{$cmd.Dispose()}
}
function Test-ParallelSchedule($Kind,$Resource,$Sql,$ExpectedLoser,$StateSql,$ExpectedState){
 $otherBuilder=[System.Data.SqlClient.SqlConnectionStringBuilder]::new($builder.ConnectionString)
 $otherBuilder['Initial Catalog']=$db
 $one=[System.Data.SqlClient.SqlConnection]::new($otherBuilder.ConnectionString)
 $two=[System.Data.SqlClient.SqlConnection]::new($otherBuilder.ConnectionString)
 $cmd1=$null;$cmd2=$null
 try{
  $one.Open();$two.Open()
  $cmd1=$one.CreateCommand();$cmd1.CommandTimeout=20
  $cmd1.CommandText="EXEC sys.sp_set_session_context N'UserId',2;"+$Sql
  $cmd2=$two.CreateCommand();$cmd2.CommandTimeout=20
  $cmd2.CommandText="EXEC sys.sp_set_session_context N'UserId',3;"+$Sql
  # User3 is assigned to both fixture targets for this test; no real assignments.
  $pending1=$cmd1.BeginExecuteNonQuery()
  $held=$false;$deadline=[DateTime]::UtcNow.AddSeconds(5)
  while([DateTime]::UtcNow -lt $deadline){
   $lockState=Invoke-TestSql -Read "BEGIN TRANSACTION;SELECT APPLOCK_TEST('public',N'$Resource','Exclusive','Transaction') AS Available;COMMIT;"
   if($lockState.Tables[0].Rows[0].Available -eq 0){$held=$true;break}
   Start-Sleep -Milliseconds 30
  }
  if(-not $held){throw 'The first writer never held its application lock.'}
  $pending2=$cmd2.BeginExecuteNonQuery()
  [void]$cmd1.EndExecuteNonQuery($pending1)
  $loser=0
  try{[void]$cmd2.EndExecuteNonQuery($pending2)}catch{
   $e=$_.Exception;while($e.InnerException){$e=$e.InnerException}
   if($e -is [System.Data.SqlClient.SqlException]){$loser=$e.Number}else{throw}
  }
  $state=(Invoke-TestSql -Read $StateSql).Tables[0].Rows[0].State
  Assert-HistoryCheck "$Kind two Admins serialized and rechecked" "$ExpectedLoser;$ExpectedState" "$loser;$state"
 }finally{
  if($cmd1){$cmd1.Dispose()};if($cmd2){$cmd2.Dispose()}
  $one.Dispose();$two.Dispose()
 }
}
Invoke-TestSql "EXEC sys.sp_set_session_context N'UserId',2;INSERT dbo.A35_TEST_ASSIGNMENTS VALUES(3,1),(3,2);"
Invoke-TestSql @'
CREATE TRIGGER dbo.A35_TEST_SalaryDelay ON dbo.LICH_SU_LUONG AFTER INSERT
AS WAITFOR DELAY '00:00:02';
'@
try{
 Test-ParallelSchedule 'Salary' 'FitLife:PT:101' @'
DECLARE @Future DATE=DATEADD(day,10,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'));
EXEC dbo.a_LenLichLuong 101,17000000,@Future;
'@ 52109 @'
SELECT CONCAT(COUNT(*),';',SUM(CASE WHEN NgayKetThuc IS NULL THEN 1 ELSE 0 END)) AS State
FROM dbo.LICH_SU_LUONG WHERE MaNV=101;
'@ '2;1'
}finally{Invoke-TestSql 'DROP TRIGGER dbo.A35_TEST_SalaryDelay;'}
Invoke-TestSql @'
CREATE TRIGGER dbo.A35_TEST_RateDelay ON dbo.HOA_HONG_CHI_NHANH AFTER INSERT
AS WAITFOR DELAY '00:00:02';
'@
try{
 Test-ParallelSchedule 'Commission' 'FitLife:A:Branch:2' @'
DECLARE @Future DATE=DATEADD(day,10,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'));
EXEC dbo.a_LenLichMucHoaHong 2,170000,@Future;
'@ 52111 @'
SELECT CONCAT(COUNT(*),';',SUM(CASE WHEN NgayKetThuc IS NULL THEN 1 ELSE 0 END)) AS State
FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=2;
'@ '2;1'
}finally{Invoke-TestSql 'DROP TRIGGER dbo.A35_TEST_RateDelay;'}

# Validate result values, including cache staleness before service execution.
$current=(Invoke-TestSql -Read 'EXEC dbo.a_TraCuuLuongHienTai 102;').Tables[0].Rows[0]
Assert-HistoryCheck 'Effective salary read identifies stale cache' '16000000;1;False' "$($current.LuongHieuLuc);$($current.LuongLuuSan);$($current.DaDongBo)"
Invoke-TestSql "EXEC sys.sp_set_session_context N'UserId',6;"
$sync=(Invoke-TestSql -Read 'EXEC dbo.a_DongBoLuongHienTai;').Tables[0].Rows[0]
$rerun=(Invoke-TestSql -Read 'EXEC dbo.a_DongBoLuongHienTai;').Tables[0].Rows[0]
Assert-HistoryCheck 'Salary synchronization only changes stale rows and reruns safely' '1;0' "$($sync.SoDongThayDoi);$($rerun.SoDongThayDoi)"

# Real procedure #55 on a mock C fixture after an effective rate transition.
# The fixture dates simulate the passage of business days; product code is unchanged.
Invoke-TestSql @'
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time');
UPDATE dbo.HOA_HONG_CHI_NHANH SET NgayKetThuc=DATEADD(day,-1,@D) WHERE MaCN=2 AND NgayKetThuc IS NOT NULL;
UPDATE dbo.HOA_HONG_CHI_NHANH SET NgayBatDau=@D WHERE MaCN=2 AND NgayKetThuc IS NULL;
INSERT dbo.LICH_HEN_PT VALUES(601,101,1,@D,'10:00',2),(602,102,2,@D,'11:00',2),(603,101,1,@D,'12:00',1);
'@
$period=(Invoke-TestSql -Read "SELECT YEAR(CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time')) AS Y,MONTH(CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time')) AS M;").Tables[0].Rows[0]
$report=Invoke-TestSql -Read "EXEC dbo.a_TinhHoaHong $($period.Y),$($period.M);"
$head=$report.Tables[0].Rows[0]
$detail=$report.Tables[2]
Assert-HistoryCheck 'Legacy commission report uses effective rate and excludes cancelled session' '2;270000;False;2' "$($head.SoBuoi);$($head.TienTuBuoiHopLe);$($head.ChuaDayDu);$($detail.Rows.Count)"

# DDL re-install must not change existing rows; original schema DDL remains unmodified.
$before=(Invoke-TestSql -Read 'SELECT COUNT(*) AS N FROM dbo.LICH_SU_LUONG;').Tables[0].Rows[0].N
foreach($batch in [regex]::Split((Get-Content -Raw -Encoding utf8 "$root/sql/07_salary_history_a.sql"),'(?im)^GO\s*$')){
 if($batch.Trim()){Invoke-TestSql $batch}
}
$after=(Invoke-TestSql -Read 'SELECT COUNT(*) AS N FROM dbo.LICH_SU_LUONG;').Tables[0].Rows[0].N
Assert-HistoryCheck 'Salary extension DDL rerun preserves data' $before $after

# Timeout must preserve the complete state and release the failing transaction.
$lockBuilder=[System.Data.SqlClient.SqlConnectionStringBuilder]::new($builder.ConnectionString)
$lockBuilder['Initial Catalog']=$db
$holder=[System.Data.SqlClient.SqlConnection]::new($lockBuilder.ConnectionString)
try{
 $holder.Open();$lockCmd=$holder.CreateCommand()
 $lockCmd.CommandText="BEGIN TRANSACTION;DECLARE @rc INT;EXEC @rc=sys.sp_getapplock @Resource=N'FitLife:PT:102',@LockMode='Exclusive',@LockOwner='Transaction',@DbPrincipal='public';"
 [void]$lockCmd.ExecuteNonQuery()
 Invoke-TestSql "EXEC sys.sp_set_session_context N'UserId',2;EXEC dbo.a35_HistoryError N'Salary lock timeout leaves all data unchanged',N'DECLARE @D DATE=DATEADD(day,12,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE ''SE Asia Standard Time''));EXEC dbo.a_LenLichLuong 102,18000000,@D',52003;"
}finally{
 if($holder.State -eq [System.Data.ConnectionState]::Open){$lockCmd.CommandText='IF XACT_STATE()<>0 ROLLBACK;';[void]$lockCmd.ExecuteNonQuery()}
 if($lockCmd){$lockCmd.Dispose()};$holder.Dispose()
}
$retest=Invoke-TestSql -Read "BEGIN TRANSACTION;DECLARE @rc INT;EXEC @rc=sys.sp_getapplock @Resource=N'FitLife:PT:102',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=0,@DbPrincipal='public';SELECT @rc AS Acquired;ROLLBACK;"
Assert-HistoryCheck 'Employee lock released after holder rollback' 'True' ($retest.Tables[0].Rows[0].Acquired -ge 0)

# Commission supports append-only future dates and cancellation of a middle pending row.
Invoke-TestSql @'
EXEC sys.sp_set_session_context N'UserId',2;
DECLARE @D DATE=CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time'),@Middle INT;
DECLARE @Next DATE=DATEADD(day,12,@D),@Last DATE=DATEADD(day,20,@D);
EXEC dbo.a_LenLichMucHoaHong 1,180000,@Next;
SELECT @Middle=MaHHCN FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=1 AND NgayBatDau=@Next;
EXEC dbo.a_LenLichMucHoaHong 1,190000,@Last;
EXEC dbo.a_HuyLichMucHoaHong 1,@Middle,N'Cancel middle future rate';
SELECT CONCAT(COUNT(*),';',SUM(CASE WHEN NgayKetThuc=DATEADD(day,-1,@Last) THEN 1 ELSE 0 END)) AS State
FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=1;
'@
$middleState=(Invoke-TestSql -Read "SELECT CONCAT(COUNT(*),';',SUM(CASE WHEN NgayKetThuc=DATEADD(day,19,CONVERT(DATE,SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time')) THEN 1 ELSE 0 END)) AS State FROM dbo.HOA_HONG_CHI_NHANH WHERE MaCN=1;").Tables[0].Rows[0].State
Assert-HistoryCheck 'Cancel middle future commission preserves successor and contiguous coverage' '3;1' $middleState
