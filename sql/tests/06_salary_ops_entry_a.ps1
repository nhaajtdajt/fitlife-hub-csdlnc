# Execute the actual entry file in child pwsh processes. SQL injection points only
# target this isolated test DB; they do not install a production NT24 adapter.
$opsRoot=Join-Path $env:TEMP ('fitlife-a94-ops-'+[guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $opsRoot)
$entry=Join-Path $root 'sql/ops/Invoke-ALuongSync.ps1'
$script:R94OpsResults=[System.Collections.Generic.List[object]]::new()
Invoke-TestSql 'CREATE TABLE dbo.A35_TEST_OPS_CALLS(CaseId VARCHAR(30) PRIMARY KEY,N INT NOT NULL);'
function Quote-R94($Value){return "'"+([string]$Value).Replace("'","''")+"'"}
function Invoke-R94Child($Name,$Body){
 # Calling a .ps1 from a wrapper does not propagate its exit code automatically.
 # Preserve the entry script's process contract instead of observing wrapper 0.
 $file=Join-Path $opsRoot ($Name+'.ps1');("`$ErrorActionPreference='Stop'`n"+$Body+"`nexit `$LASTEXITCODE")|Set-Content -LiteralPath $file -Encoding utf8
 $psi=[System.Diagnostics.ProcessStartInfo]::new()
 $psi.FileName=(Get-Process -Id $PID).Path;$psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
 $psi.RedirectStandardOutput=$true;$psi.RedirectStandardError=$true
 foreach($arg in @('-NoProfile','-NonInteractive','-File',$file)){[void]$psi.ArgumentList.Add($arg)}
 $p=[System.Diagnostics.Process]::new();$p.StartInfo=$psi
 try{
  [void]$p.Start();$stdout=$p.StandardOutput.ReadToEndAsync();$stderr=$p.StandardError.ReadToEndAsync()
  if(-not $p.WaitForExit(55000)){$p.Kill();throw "Entry-point test $Name exceeded 55 seconds"}
  $answer=[pscustomobject]@{Case=$Name;Exit=$p.ExitCode;Stdout=$stdout.GetAwaiter().GetResult();Stderr=$stderr.GetAwaiter().GetResult()}
  $script:R94OpsResults.Add($answer);return $answer
 }finally{$p.Dispose()}
}
foreach($case in @(@('TransientThenSuccess','First',0,2,1),@('TransientExhaustion','Always',1,3,2),@('BusinessNotRetried','Business',1,1,0),@('PermissionNotRetried','Permission',1,1,0))){
 $name=$case[0];$mode=$case[1];$log=Join-Path $opsRoot ($name+'.jsonl');$delayFile=Join-Path $opsRoot ($name+'.delay')
 Invoke-TestSql "INSERT dbo.A35_TEST_OPS_CALLS VALUES('$name',0);"
 $sql="UPDATE dbo.A35_TEST_OPS_CALLS SET N=N+1 WHERE CaseId='$name';DECLARE @N INT=(SELECT N FROM dbo.A35_TEST_OPS_CALLS WHERE CaseId='$name');"
 if($mode -eq 'First'){$sql+="IF @N=1 THROW 52003,N'Injected first employee-lock timeout',1;"}
 if($mode -eq 'Always'){$sql+="THROW 52003,N'Injected employee-lock timeout',1;"}
 if($mode -eq 'Business'){$sql+="THROW 52103,N'Injected invalid managed salary data',1;"}
 if($mode -eq 'Permission'){$sql+="EXECUTE AS USER='a35_pt_user';UPDATE dbo.NHAN_VIEN SET HoTen=N'Unauthorized' WHERE MaNV=101;"}
 $sql+="EXEC sys.sp_set_session_context N'UserId',6;EXEC dbo.a_DongBoLuongHienTai;"
 $testBuilder=[System.Data.SqlClient.SqlConnectionStringBuilder]::new($builder.ConnectionString);$testBuilder['Initial Catalog']=$db
 $body=@'
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Data
$call={
 param($Server,$Database)
 $c=[System.Data.SqlClient.SqlConnection]::new(__CONNECTION__)
 try{
  $c.Open();$cmd=$c.CreateCommand();$cmd.CommandText=__SQL__
  $reader=$cmd.ExecuteReader()
  try{if(-not $reader.Read()){throw 'No status returned'};[pscustomobject]@{Date=$reader.GetDateTime(0).ToString('yyyy-MM-dd');Changed=$reader.GetInt32(1)}}finally{$reader.Dispose();$cmd.Dispose()}
 }finally{$c.Dispose()}
}
$delay={param($Seconds) Add-Content -LiteralPath __DELAY__ -Value $Seconds}
& __ENTRY__ -Server __SERVER__ -Database __DATABASE__ -LogPath __LOG__ -SqlCall $call -Delay $delay
'@
 foreach($pair in @(@('__CONNECTION__',$testBuilder.ConnectionString),@('__SQL__',$sql),@('__DELAY__',$delayFile),@('__ENTRY__',$entry),@('__SERVER__',$Server),@('__DATABASE__',$db),@('__LOG__',$log))){$body=$body.Replace($pair[0],(Quote-R94 $pair[1]))}
 $result=Invoke-R94Child $name $body
 $logs=@(Get-Content -LiteralPath $log|ForEach-Object{$_|ConvertFrom-Json})
 $attempts=@($logs|Where-Object{$_.'Attempt'})
 $delays=if(Test-Path $delayFile){@(Get-Content -LiteralPath $delayFile)}else{@()}
 $calls=(Invoke-TestSql -Read "SELECT N FROM dbo.A35_TEST_OPS_CALLS WHERE CaseId='$name';").Tables[0].Rows[0].N
 $same=(@($logs|Where-Object{$_.Server -ne $Server -or $_.Database -ne $db}).Count -eq 0)
 $times=(@($attempts|Where-Object{-not $_.FinishedUtc -or -not $_.StartedUtc}).Count -eq 0)
 $delayOK=(@($delays|Where-Object{$_ -ne '60'}).Count -eq 0)
 $expected="$($case[2]);$($case[3]);$($case[3]);$($case[4]);True;True;True"
 Assert-HistoryCheck "R01/R03 real entry $name exit attempts SQLcalls delays args logs" $expected "$($result.Exit);$($attempts.Count);$calls;$($delays.Count);$same;$times;$delayOK"
 $expectedCodes=switch($mode){'First'{'52003,'};'Always'{'52003,52003,52003'};'Business'{'52103'};'Permission'{'229'}}
 Assert-HistoryCheck "R03 real entry $name SQL error classification" $expectedCodes (($attempts|ForEach-Object{[string]$_.ErrorNumber}) -join ',')
}
# Mandatory argument failure is noninteractive, does not invoke SQL or create a log.
$missingLog=Join-Path $opsRoot 'missing.jsonl'
$missing=Invoke-R94Child 'MissingDatabase' ("& "+(Quote-R94 $entry)+" -Server "+(Quote-R94 $Server)+" -LogPath "+(Quote-R94 $missingLog))
Assert-HistoryCheck 'R01 real entry missing parameter exits nonzero without SQL/log' 'True;False' "$($missing.Exit -ne 0);$(Test-Path $missingLog)"
# Default production SQL path, strict certificate validation: failure is expected on
# an unprovisioned TLS/NT24 instance; never lower TrustServerCertificate in product.
$defaultLog=Join-Path $opsRoot 'default.jsonl'
$default=Invoke-R94Child 'DefaultStrictTLS' ("& "+(Quote-R94 $entry)+" -Server "+(Quote-R94 $Server)+" -Database "+(Quote-R94 $db)+" -LogPath "+(Quote-R94 $defaultLog)+" -Delay {param(`$s)}")
$defaultRows=@(Get-Content $defaultLog|ForEach-Object{$_|ConvertFrom-Json})
$kept=($defaultRows[0].Server -eq $Server -and $defaultRows[0].Database -eq $db)
$failedSQL=@($defaultRows|Where-Object{$_.Status -eq 'Failed' -and $null -ne $_.ErrorNumber}).Count
Assert-HistoryCheck 'R01 default entry preserves args and fails safely at SQL/TLS dependency' '1;True;True' "$($default.Exit);$kept;$($failedSQL -ge 1)"
# Real connection failure (no injected SqlCall) with delay observation; no waiting 60s.
$networkLog=Join-Path $opsRoot 'network.jsonl'
$network=Invoke-R94Child 'ConnectionFailure' ("& "+(Quote-R94 $entry)+" -Server 'tcp:127.0.0.1,1' -Database "+(Quote-R94 $db)+" -LogPath "+(Quote-R94 $networkLog)+" -Delay {param(`$s)}")
$networkRows=@(Get-Content $networkLog|ForEach-Object{$_|ConvertFrom-Json})
$failedNetwork=@($networkRows|Where-Object{$_.Status -eq 'Failed'})
Assert-HistoryCheck 'R01 default entry real connection failure exits with bounded attempts' '1;True;True' "$($network.Exit);$($failedNetwork.Count -ge 1 -and $failedNetwork.Count -le 3);$($networkRows[0].Server -eq 'tcp:127.0.0.1,1')"
$script:R94OpsResults|ConvertTo-Json -Depth 5|Set-Content -LiteralPath (Join-Path $env:TEMP 'fitlife-a94-ops-entry.json') -Encoding utf8
Write-Output "Entry-point evidence directory: $opsRoot"
