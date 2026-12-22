[CmdletBinding()]
param(
 [string]$Server='.\SQLEXPRESS',
 [string]$OutputPath=(Join-Path $env:TEMP ('fitlife-a35-'+[guid]::NewGuid().ToString('N')+'.json'))
)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Data
$root=Split-Path (Split-Path $PSScriptRoot)
$builder=[System.Data.SqlClient.SqlConnectionStringBuilder]::new()
$builder['Data Source']=$Server;$builder['Initial Catalog']='master';$builder['Integrated Security']=$true
# Isolated test instance only. Production NT24/TLS/account provisioning is separate.
$builder['Encrypt']=$true;$builder['TrustServerCertificate']=$true
$connection=[System.Data.SqlClient.SqlConnection]::new($builder.ConnectionString)
$db='FitLife_A35_Test_'+[guid]::NewGuid().ToString('N').Substring(0,8)
$checks=@();$complete=$false;$failure=$null;$version=$null
function Invoke-TestSql([string]$Sql,[switch]$Read){
 $command=$connection.CreateCommand();$command.CommandText=$Sql;$command.CommandTimeout=60
 try{
  if($Read){
   $adapter=[System.Data.SqlClient.SqlDataAdapter]::new($command);$data=[System.Data.DataSet]::new()
   try{[void]$adapter.Fill($data);return ,$data}finally{$adapter.Dispose()}
  }else{[void]$command.ExecuteNonQuery()}
 }finally{$command.Dispose()}
}
try{
 $connection.Open()
 $preflight=Invoke-TestSql -Read -Sql @'
SELECT CONVERT(varchar(50),SERVERPROPERTY('ProductVersion')) AS Version,
 CONVERT(varchar(100),SERVERPROPERTY('Edition')) AS Edition;
SELECT process_physical_memory_low FROM sys.dm_os_process_memory;
'@
 $version=$preflight.Tables[0].Rows[0].Version
 if($version -notlike '16.*' -or $preflight.Tables[0].Rows[0].Edition -notlike '*Express*'){
  throw 'NT35 acceptance requires SQL Server 2022 Express.'
 }
 if($preflight.Tables[1].Rows[0].process_physical_memory_low){throw 'SQL Server reports memory pressure; tests not started.'}
 Invoke-TestSql "CREATE DATABASE [$db]"
 $connection.ChangeDatabase($db)
 foreach($file in @('01_tables_a.sql','02_procs_a.sql','03_write_procs_a.sql','05_permissions_a.sql',
                    '07_salary_history_a.sql','08_admin_procs_a.sql','09_admin_permissions_a.sql',
                    '10_history_admin_procs_a.sql','11_history_permissions_a.sql',
                    'tests/04_admin_a.test.sql','tests/05_history_admin_a.test.sql')){
  $source=Get-Content -Raw -Encoding utf8 (Join-Path "$root/sql" $file)
  foreach($batch in [regex]::Split($source,'(?im)^GO\s*$')){
   if($batch.Trim()){Invoke-TestSql $batch}
  }
 }
 . (Join-Path $PSScriptRoot '05_history_concurrency_a.ps1')
 foreach($batch in [regex]::Split((Get-Content -Raw -Encoding utf8 (Join-Path $PSScriptRoot '06_review_fixes_a.test.sql')),'(?im)^GO\s*$')){
  if($batch.Trim()){Invoke-TestSql $batch}
 }
 . (Join-Path $PSScriptRoot '06_review_fixes_concurrency_a.ps1')
 . (Join-Path $PSScriptRoot '06_salary_ops_entry_a.ps1')
 $complete=$true
}catch{
 $failure=$_.Exception.Message
}finally{
 if($connection.State -eq [System.Data.ConnectionState]::Open){
  try{
   Invoke-TestSql 'IF XACT_STATE()<>0 ROLLBACK;'
   if($connection.Database -eq $db){
    $result=Invoke-TestSql -Read 'SELECT Test,Expected,Actual,Result FROM dbo.A35_TEST_RESULTS ORDER BY Id;'
    $checks=@($result.Tables[0].Rows | ForEach-Object {
     [pscustomobject]@{Test=$_.Test;Expected=$_.Expected;Actual=$_.Actual;Result=$_.Result}
    })
   }
  }catch{if(-not $failure){$failure=$_.Exception.Message};$complete=$false}
 }
 $connection.Dispose()
 $failed=@($checks | Where-Object Result -ne 'PASS').Count
 if($checks.Count -eq 0 -or $failed){$complete=$false}
 [pscustomobject]@{Database=$db;Server=$Server;Version=$version;
  Scope='NT35 administration and history; NT24 and C are test fixtures, not real integration';
  Complete=$complete;Failure=$failure;Checks=$checks;
  ReviewConcurrency=@($script:R94Concurrency);
  NotVerifiedIntegrations=@('Production NT24 identity/mapping and trusted salary-service initializer/TLS account are not provisioned.',
                           'Real Module C booking API and its shared locking protocol are not integrated.')} |
  ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $OutputPath -Encoding utf8
}
Write-Output "Database=$db; Tests=$($checks.Count); Failed=$failed; Complete=$complete"
Write-Output "Evidence=$OutputPath"
if(-not $complete){throw "NT35 test run incomplete: $failure"}
