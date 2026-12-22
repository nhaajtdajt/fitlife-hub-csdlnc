[CmdletBinding()]
param(
 [string]$Server='.\SQLEXPRESS',
 [ValidateSet('Mock','C')][string]$DataMode='Mock',
 [ValidateSet('Realistic','Large')][string[]]$Datasets=@('Realistic','Large'),
 [int]$Seed=20261222,[datetime]$ReferenceDate='2026-12-22',
 [ValidateRange(0,2147483647)][int]$MaNV=0,
 [ValidateRange(70000,99000)][int]$MockRows=87000,
 [ValidateRange(3,30)][int]$Repetitions=5,
 [ValidateRange(1,5)][int]$Warmups=2,
 [Parameter(Mandatory)][string]$OutputDirectory,
 [string]$PreparedCDatabase,[string]$CProvenancePath,[switch]$ConfirmIsolatedC
)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Data
$root=Split-Path (Split-Path $PSScriptRoot)
$out=[IO.Path]::GetFullPath($OutputDirectory)
if((Test-Path $out) -and @(Get-ChildItem -Force $out).Count){throw 'Output directory must be new or empty; evidence is never overwritten.'}
$provenance=$null
if($DataMode -eq 'C'){
 if(-not $ConfirmIsolatedC -or $PreparedCDatabase -notmatch '^FitLife_A63_Bench_[A-Za-z0-9_]+$' -or -not $CProvenancePath -or -not(Test-Path -LiteralPath $CProvenancePath)){
  throw 'C mode requires a prepared isolated FitLife_A63_Bench_* DB, ConfirmIsolatedC and a provenance manifest.'
 }
 $provenance=Get-Content -LiteralPath $CProvenancePath -Raw|ConvertFrom-Json
 if($provenance.Repository -ne 'nhaajtdajt/fitlife-hub-csdlnc' -or $provenance.Issue -ne 61 -or $provenance.SourceCommit -notmatch '^[a-f0-9]{40}$' -or -not $provenance.Owner -or $provenance.Dataset -notin @('Realistic','Large') -or -not $provenance.SourceDescription){throw 'Incomplete C provenance; no official benchmark performed.'}
 $Datasets=@($provenance.Dataset)
}
[void](New-Item -ItemType Directory -Path $out -Force)
[IO.File]::WriteAllText((Join-Path $out '.gitattributes'),"# Preserve native SQL InfoMessage whitespace and XML bytes as captured.`n*.txt -text whitespace=-blank-at-eol`n*.sqlplan -text`n*.png binary`n",[Text.UTF8Encoding]::new($false))
$builder=[System.Data.SqlClient.SqlConnectionStringBuilder]::new()
$builder['Data Source']=$Server;$builder['Initial Catalog']='master';$builder['Integrated Security']=$true
# Local isolated test instance only, not the production TLS/service-account contract.
$builder['Encrypt']=$true;$builder['TrustServerCertificate']=$true
$c=[System.Data.SqlClient.SqlConnection]::new($builder.ConnectionString)
$messages=[Collections.Generic.List[string]]::new()
$handler=[System.Data.SqlClient.SqlInfoMessageEventHandler]{param($s,$e) $messages.Add($e.Message)}
$c.add_InfoMessage($handler)
$samples=[Collections.Generic.List[object]]::new();$runs=[Collections.Generic.List[object]]::new()
$checks=[Collections.Generic.List[object]]::new();$complete=$false;$failure=$null;$environment=$null
function Exec([string]$Sql){
 $cmd=$c.CreateCommand();$cmd.CommandText=$Sql;$cmd.CommandTimeout=180
 try{[void]$cmd.ExecuteNonQuery()}finally{$cmd.Dispose()}
}
function Query([string]$Sql){
 $cmd=$c.CreateCommand();$cmd.CommandText=$Sql;$cmd.CommandTimeout=180
 $a=[System.Data.SqlClient.SqlDataAdapter]::new($cmd);$d=[System.Data.DataSet]::new()
 try{[void]$a.Fill($d);return ,$d}finally{$a.Dispose();$cmd.Dispose()}
}
function Rows($Table){return @($Table.Rows|ForEach-Object{$o=[ordered]@{};foreach($col in $Table.Columns){$o[$col.ColumnName]=if($_[$col] -is [DBNull]){$null}else{$_[$col]}};[pscustomobject]$o})}
function Check($Name,$Expected,$Actual,[bool]$OK){
 $checks.Add([pscustomobject]@{Test=$Name;Expected=$Expected;Actual=$Actual;Result=$(if($OK){'PASS'}else{'FAIL'})})
 if(-not $OK){throw "$Name failed: $Actual"}
}
function Install($File){foreach($batch in [regex]::Split((Get-Content -LiteralPath $File -Raw -Encoding utf8),'(?im)^GO\s*$')){if($batch.Trim()){Exec $batch}}}
function Invoke-Workload($Sql,$PlanStem=''){
 Exec 'SET STATISTICS IO ON;SET STATISTICS TIME ON;'
 if($PlanStem){Exec 'SET STATISTICS XML ON;'}
 $messages.Clear()
 $cmd=$c.CreateCommand();$cmd.CommandTimeout=180
 # The final execution-time message is the outer sp_executesql call (whole workload).
 # Keep all raw messages; do not sum nested statement CPU/elapsed and double-count.
 $cmd.CommandText="EXEC sys.sp_executesql @BenchmarkSql,N'@MaNV INT,@ReferenceDate DATE,@MonthStart DATE,@Year INT,@Month INT',@MaNV,@ReferenceDate,@MonthStart,@Year,@Month;"
 [void]$cmd.Parameters.Add('@BenchmarkSql',[Data.SqlDbType]::NVarChar,-1);$cmd.Parameters['@BenchmarkSql'].Value=$Sql
 foreach($p in @(@('@MaNV',[Data.SqlDbType]::Int,$selectedPT),@('@ReferenceDate',[Data.SqlDbType]::Date,$ReferenceDate.Date),
  @('@MonthStart',[Data.SqlDbType]::Date,$monthStart),@('@Year',[Data.SqlDbType]::Int,$monthStart.Year),@('@Month',[Data.SqlDbType]::Int,$monthStart.Month))){
  [void]$cmd.Parameters.Add($p[0],$p[1]);$cmd.Parameters[$p[0]].Value=$p[2]
 }
 $a=[System.Data.SqlClient.SqlDataAdapter]::new($cmd);$d=[System.Data.DataSet]::new();$watch=[Diagnostics.Stopwatch]::StartNew()
 try{[void]$a.Fill($d)}finally{$watch.Stop();$a.Dispose();$cmd.Dispose()}
 $raw=$messages -join "`n";Exec 'SET STATISTICS XML OFF;SET STATISTICS IO OFF;SET STATISTICS TIME OFF;'
 $plans=[Collections.Generic.List[string]]::new()
 foreach($table in @($d.Tables)){
  if($table.Columns.Count -eq 1 -and $table.Rows.Count -gt 0 -and [string]$table.Rows[0][0] -match '<ShowPlanXML\b'){
   foreach($row in $table.Rows){
    $name="$PlanStem-$($plans.Count+1).sqlplan";[IO.File]::WriteAllText((Join-Path $out $name),[string]$row[0],[Text.UTF8Encoding]::new($false));$plans.Add($name)
   }
   $d.Tables.Remove($table)
  }
 }
 $rowCounts=@($d.Tables|ForEach-Object{$_.Rows.Count})
 $logBytes=$null
 if($d.Tables.Count -and $d.Tables[0].Columns.Contains('LogBytes')){$logBytes=[long]$d.Tables[0].Rows[0].LogBytes;$d.Tables[0].Columns.Remove('LogBytes')}
 # The report's observation timestamp is intentionally volatile; all other fields
 # (including provisional/incomplete flags, money and every detail) must match exactly.
 if($d.Tables.Count -and $d.Tables[0].Columns.Contains('ThoiDiemBaoCao')){$d.Tables[0].Columns.Remove('ThoiDiemBaoCao')}
 # STATISTICS XML interleaves extra result sets; normalize adapter table names
 # after removing them, without changing any business column or row order.
 for($i=0;$i -lt $d.Tables.Count;$i++){$d.Tables[$i].TableName="Business$i"}
 $canonical=$d.GetXml()
 $times=[regex]::Matches($raw,'SQL Server Execution Times:\s*CPU time = (\d+) ms,\s*elapsed time = (\d+) ms\.')
 if(-not $times.Count){throw 'Missing actual STATISTICS TIME output.'}
 $t=$times[$times.Count-1]
 $io=@([regex]::Matches($raw,"Table '([^']+)'. Scan count (\d+), logical reads (\d+), physical reads (\d+)" )|ForEach-Object{
  [pscustomobject]@{Table=$_.Groups[1].Value;ScanCount=[long]$_.Groups[2].Value;LogicalReads=[long]$_.Groups[3].Value;PhysicalReads=[long]$_.Groups[4].Value}
 })
 $result=[pscustomobject]@{Canonical=$canonical;Data=$d;CpuMs=[long]$t.Groups[1].Value;ElapsedMs=[long]$t.Groups[2].Value;
  ClientMs=$watch.Elapsed.TotalMilliseconds;LogicalReads=($io|Measure-Object LogicalReads -Sum).Sum;
  PhysicalReads=($io|Measure-Object PhysicalReads -Sum).Sum;IO=$io;RowCounts=$rowCounts;Raw=$raw;Plans=@($plans);LogBytes=$logBytes}
 return $result
}
function Snapshot {
 $saved=@{}
 foreach($pair in @(@('CHI_NHANH','MaCN'),@('NHAN_VIEN','MaNV'),@('LICH_SU_CONG_TAC','MaLSCT'),@('HOA_HONG_CHI_NHANH','MaHHCN'),@('LICH_HEN_PT','MaLH'))){
  $x=Query "SELECT * FROM dbo.[$($pair[0])] ORDER BY [$($pair[1])] FOR XML RAW('r'),ROOT('rows'),BINARY BASE64;"
  $saved[$pair[0]]=([string[]]@($x.Tables[0].Rows|ForEach-Object{[string]$_[0]})) -join ''
 };return $saved
}
try{
 $c.Open();Exec 'SET LANGUAGE us_english;SET NOCOUNT ON;SET IMPLICIT_TRANSACTIONS OFF;'
 $envData=Query @'
SELECT CONVERT(VARCHAR(50),SERVERPROPERTY('ProductVersion')) AS Version,CONVERT(VARCHAR(100),SERVERPROPERTY('Edition')) AS Edition,@@LANGUAGE AS Language;
SELECT cpu_count,physical_memory_kb FROM sys.dm_os_sys_info;
SELECT name,value_in_use FROM sys.configurations WHERE name IN('max server memory (MB)','max degree of parallelism','cost threshold for parallelism');
SELECT process_physical_memory_low,process_virtual_memory_low FROM sys.dm_os_process_memory;
'@
 $environment=[ordered]@{Server=$Server;SQL=(Rows $envData.Tables[0])[0];Host=(Rows $envData.Tables[1])[0];Configuration=(Rows $envData.Tables[2]);Memory=(Rows $envData.Tables[3])[0];
  Client=[ordered]@{PowerShell=$PSVersionTable.PSVersion.ToString();Provider='System.Data.SqlClient';Encrypt=$true;TrustServerCertificate=$true};
  MainBaseline='49c8d8e';Cache='Warm only; no DBCC cache clearing';Order='A B B A; A=without candidate, B=with candidate';RepetitionsPerBlock=$Repetitions;WarmupsPerBlock=$Warmups}
 if($environment.SQL.Version -notlike '16.*' -or $environment.SQL.Edition -notlike '*Express*'){throw 'SQL Server 2022 Express required.'}
 if($environment.Memory.process_physical_memory_low -or $environment.Memory.process_virtual_memory_low){throw 'Memory pressure detected; benchmark not started.'}
 $source=Get-Content (Join-Path $PSScriptRoot '02_queries.sql') -Raw
 $workloads=[ordered]@{}
 foreach($m in [regex]::Matches($source,'(?ms)^-- (A63_\w+)\r?\n(.*?)(?=^-- A63_|\z)')){$workloads[$m.Groups[1].Value]=$m.Groups[2].Value.Trim()}
 $workloads['W_CLOSE_HISTORY']=Get-Content (Join-Path $PSScriptRoot '05_write_probe.sql') -Raw
 $monthStart=[datetime]::new($ReferenceDate.Year,$ReferenceDate.Month,1).AddMonths(-1)
 foreach($dataset in $Datasets){
  if($DataMode -eq 'Mock'){
   $db='FitLife_A59_Bench_'+$dataset+'_'+[guid]::NewGuid().ToString('N').Substring(0,8)
   $c.ChangeDatabase('master');Exec "CREATE DATABASE [$db]";$c.ChangeDatabase($db)
   Install (Join-Path $root 'sql/01_tables_a.sql')
   Exec "EXEC sys.sp_set_session_context N'A.Dataset',N'$dataset';EXEC sys.sp_set_session_context N'A.Seed',$Seed;EXEC sys.sp_set_session_context N'A.ReferenceDate',N'$($ReferenceDate.ToString('yyyy-MM-dd'))';EXEC sys.sp_set_session_context N'A.TargetDatabase',N'$db';"
   Install (Join-Path $root 'sql/06_seed_a.sql')
   [void](Query (Get-Content (Join-Path $root 'sql/tests/03_seed_a.test.sql') -Raw))
   Exec "DECLARE @MonthStart DATE='$($monthStart.ToString('yyyyMMdd'))',@MockRows INT=$MockRows;`n$(Get-Content (Join-Path $PSScriptRoot '01_mock_c.sql') -Raw)"
   Install (Join-Path $root 'sql/02_procs_a.sql')
  }else{
   $db=$PreparedCDatabase;$c.ChangeDatabase($db)
   # Do not replace official C/A DDL or procedures. Require approved report verbatim.
   $definition=(Query "SELECT OBJECT_DEFINITION(OBJECT_ID('dbo.a_TinhHoaHong')) AS D;").Tables[0].Rows[0].D
   $expected=[regex]::Match((Get-Content (Join-Path $root 'sql/02_procs_a.sql') -Raw),'(?s)(CREATE OR ALTER PROCEDURE.*?)(?:\r?\nGO\s*$)').Groups[1].Value
   if(-not ([string]$definition).Replace("`r",'').Trim().Equals($expected.Replace("`r",'').Trim(),[StringComparison]::Ordinal)){throw 'Prepared C DB report differs from approved main procedure.'}
   if((Query "SELECT COUNT(*) AS N FROM sys.columns WHERE object_id=OBJECT_ID('dbo.LICH_HEN_PT') AND name='MaGHV';").Tables[0].Rows[0].N -ne 1){throw 'Full C schema (including MaGHV) required, not a six-column mock.'}
   if((Query "SELECT COUNT(*) AS N FROM sys.foreign_key_columns WHERE parent_object_id=OBJECT_ID('dbo.LICH_HEN_PT') AND COL_NAME(parent_object_id,parent_column_id) IN('MaNV','MaCN','MaGHV');").Tables[0].Rows[0].N -lt 3){throw 'Official C FK handoff incomplete.'}
  }
  if((Query "SELECT COUNT(*) AS N FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.LICH_SU_CONG_TAC') AND name='IX_A63_LSCT_Coverage';").Tables[0].Rows[0].N){throw 'Candidate already exists; prepare a fresh test snapshot.'}
  $selectedPT=if($MaNV -gt 0){$MaNV}else{[int](Query 'SELECT MIN(MaNV) AS N FROM dbo.NHAN_VIEN WHERE ChucVu=N''PT'';').Tables[0].Rows[0].N}
  Exec "DECLARE @MonthStart DATE='$($monthStart.ToString('yyyyMMdd'))',@ReferenceDate DATE='$($ReferenceDate.ToString('yyyyMMdd'))',@MaNV INT=$selectedPT;`n$(Get-Content (Join-Path $PSScriptRoot '04_validate.sql') -Raw)"
  Check "$dataset benchmark integrity and two-sided transfer" 'validation succeeds' 'valid' $true
  foreach($table in @('CHI_NHANH','NHAN_VIEN','LICH_SU_CONG_TAC','HOA_HONG_CHI_NHANH','LICH_HEN_PT')){Exec "UPDATE STATISTICS dbo.[$table] WITH FULLSCAN;"}
  $distribution=Query @'
SELECT 'CHI_NHANH' AS TableName,COUNT_BIG(*) AS Rows FROM dbo.CHI_NHANH UNION ALL SELECT 'NHAN_VIEN',COUNT_BIG(*) FROM dbo.NHAN_VIEN UNION ALL SELECT 'LICH_SU_CONG_TAC',COUNT_BIG(*) FROM dbo.LICH_SU_CONG_TAC UNION ALL SELECT 'HOA_HONG_CHI_NHANH',COUNT_BIG(*) FROM dbo.HOA_HONG_CHI_NHANH UNION ALL SELECT 'LICH_HEN_PT',COUNT_BIG(*) FROM dbo.LICH_HEN_PT;
SELECT TrangThai,COUNT_BIG(*) AS Rows,COUNT(DISTINCT MaNV) AS PTs FROM dbo.LICH_HEN_PT GROUP BY TrangThai ORDER BY TrangThai;
SELECT OBJECT_NAME(i.object_id) AS TableName,i.name,i.is_unique,i.is_primary_key,i.is_unique_constraint,i.type_desc,c.name AS ColumnName,ic.key_ordinal,ic.is_included_column FROM sys.indexes i JOIN sys.index_columns ic ON i.object_id=ic.object_id AND i.index_id=ic.index_id JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE i.object_id IN(OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH'),OBJECT_ID('dbo.LICH_HEN_PT')) ORDER BY i.object_id,i.index_id,ic.index_column_id;
SELECT compatibility_level,is_read_committed_snapshot_on,is_auto_update_stats_on FROM sys.databases WHERE database_id=DB_ID();
'@
  $before=Snapshot;$expectedResults=@{};$expectedReports=@{};$planFiles=[Collections.Generic.List[object]]::new();$sizes=[Collections.Generic.List[object]]::new()
  foreach($report in @('A63_MONTH_PT','A63_MONTH_ALL')){
   $filter=if($report -eq 'A63_MONTH_PT'){"AND l.MaNV=$selectedPT"}else{''}
   $expectedReports[$report]=(Query "SELECT COUNT_BIG(*) AS Sessions,SUM(CONVERT(DECIMAL(38,0),h.MucHoaHongMoiBuoi)) AS Money FROM dbo.LICH_HEN_PT l JOIN dbo.HOA_HONG_CHI_NHANH h ON h.MaCN=l.MaCN AND h.NgayBatDau<=l.NgayTap AND(h.NgayKetThuc IS NULL OR h.NgayKetThuc>=l.NgayTap) WHERE l.TrangThai=2 AND l.NgayTap>='$($monthStart.ToString('yyyyMMdd'))' AND l.NgayTap<'$($monthStart.AddMonths(1).ToString('yyyyMMdd'))' $filter;").Tables[0].Rows[0]
  }
  $block=0
  foreach($variant in @('Without','With','With','Without')){
   $block++
   if($variant -eq 'With'){Install (Join-Path $PSScriptRoot '03_candidate.sql')}
   else{Exec "IF EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.LICH_SU_CONG_TAC') AND name='IX_A63_LSCT_Coverage') DROP INDEX IX_A63_LSCT_Coverage ON dbo.LICH_SU_CONG_TAC;"}
   $size=Query "SELECT i.name,COALESCE(SUM(p.used_page_count),0)*8 AS UsedKB,COALESCE(SUM(p.reserved_page_count),0)*8 AS ReservedKB FROM sys.indexes i LEFT JOIN sys.dm_db_partition_stats p ON p.object_id=i.object_id AND p.index_id=i.index_id WHERE i.object_id=OBJECT_ID('dbo.LICH_SU_CONG_TAC') GROUP BY i.name;"
   foreach($s in (Rows $size.Tables[0])){$sizes.Add([pscustomobject]@{Block=$block;Variant=$variant;Index=$s.name;UsedKB=$s.UsedKB;ReservedKB=$s.ReservedKB})}
   foreach($key in $workloads.Keys){
    for($w=0;$w -lt $Warmups;$w++){
     $answer=Invoke-Workload $workloads[$key]
     if(-not $expectedResults.ContainsKey($key)){$expectedResults[$key]=$answer.Canonical}
     if(-not $answer.Canonical.Equals($expectedResults[$key],[StringComparison]::Ordinal)){throw "Warmup output mismatch $dataset/$variant/$key"}
     $answer.Data.Dispose()
    }
    for($rep=1;$rep -le $Repetitions;$rep++){
     $answer=Invoke-Workload $workloads[$key]
     $same=$answer.Canonical.Equals($expectedResults[$key],[StringComparison]::Ordinal)
     Check "$dataset/$block/$variant/$key/$rep output" 'exact same business output' $(if($same){'equal'}else{'different'}) $same
     if($key -like '*MONTH*'){
      $h=$answer.Data.Tables[0].Rows[0];$details=$answer.Data.Tables[2]
      if([long]$h.SoBuoi -ne $details.Rows.Count -or [long]$h.SoBuoi -ne [long]$expectedReports[$key].Sessions -or $h.TienTuBuoiHopLe -ne $expectedReports[$key].Money -or [long]$h.SoBatThuong -ne 0 -or [bool]$h.ChuaDayDu){throw 'Report header/detail/completed-filter/money invariant failed.'}
     }
     $file="$dataset-$block-$variant-$key-$rep.txt";[IO.File]::WriteAllText((Join-Path $out $file),$answer.Raw,[Text.UTF8Encoding]::new($false))
     $samples.Add([pscustomobject]@{Dataset=$dataset;DataMode=$DataMode;Database=$db;Variant=$variant;Block=$block;Query=$key;Repetition=$rep;
      CpuMs=$answer.CpuMs;ElapsedMs=$answer.ElapsedMs;ClientMs=$answer.ClientMs;LogicalReads=$answer.LogicalReads;PhysicalReads=$answer.PhysicalReads;
      RowCounts=$answer.RowCounts;IO=$answer.IO;LogBytes=$answer.LogBytes;OutputEqual=$same;Messages=$file})
     $answer.Data.Dispose()
    }
    if($block -in @(1,2)){
     $stem="$dataset-$variant-$key-plan";$answer=Invoke-Workload $workloads[$key] $stem
     if(-not $answer.Canonical.Equals($expectedResults[$key],[StringComparison]::Ordinal)){throw "Plan execution output mismatch: $key"}
     if(-not $answer.Plans.Count){throw 'Actual execution plan missing.'}
     $planFiles.Add([pscustomobject]@{Query=$key;Variant=$variant;Files=$answer.Plans});$answer.Data.Dispose()
    }
   }
   Write-Output "$dataset block $block $variant completed"
  }
  $after=Snapshot
  foreach($table in $before.Keys){Check "$dataset $table unchanged" 'exact same rows/all columns' $(if($before[$table].Equals($after[$table],[StringComparison]::Ordinal)){'equal'}else{'different'}) ($before[$table].Equals($after[$table],[StringComparison]::Ordinal))}
  Check "$dataset no open transaction" '0' (Query 'SELECT @@TRANCOUNT AS N;').Tables[0].Rows[0].N ((Query 'SELECT @@TRANCOUNT AS N;').Tables[0].Rows[0].N -eq 0)
  $runs.Add([pscustomobject]@{Dataset=$dataset;DataMode=$DataMode;Database=$db;Seed=$Seed;ReferenceDate=$ReferenceDate.ToString('yyyy-MM-dd');Month=$monthStart.ToString('yyyy-MM');MaNV=$selectedPT;
   Counts=(Rows $distribution.Tables[0]);Statuses=(Rows $distribution.Tables[1]);OriginalIndexes=(Rows $distribution.Tables[2]);DatabaseOptions=(Rows $distribution.Tables[3]);IndexSpace=@($sizes);Plans=@($planFiles);Provenance=$provenance})
 }
 $complete=$true
}catch{$failure=$_.Exception.Message;Write-Warning $failure}
finally{
 try{if($c.State -eq 'Open'){Exec 'SET STATISTICS XML OFF;SET STATISTICS IO OFF;SET STATISTICS TIME OFF;IF XACT_STATE()<>0 ROLLBACK;'}}catch{}
 $c.remove_InfoMessage($handler);$c.Dispose()
 [ordered]@{Complete=$complete;Failure=$failure;DataMode=$DataMode;Environment=$environment;Runs=@($runs);Samples=@($samples);Checks=@($checks);
  Limitations=@('No production NT24/C integration claim from mock','Warm cache, one shared Express instance, no concurrency throughput benchmark','Full report consumes all three result sets; only volatile observation timestamp excluded from equality','Write probe is rollback UPDATE of NgayKetThuc, not full transfer or MaCNHienTai scheduler benchmark')}|
  ConvertTo-Json -Depth 16|Set-Content -LiteralPath (Join-Path $out 'results.json') -Encoding utf8
}
if(-not $complete){throw "Benchmark incomplete: $failure"}
Write-Output "Evidence: $out/results.json"
