[CmdletBinding()]
param([Parameter(Mandatory)][string]$EvidenceDirectory,[string]$Server='.\SQLEXPRESS')
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Data
$folder=[IO.Path]::GetFullPath($EvidenceDirectory)
$result=Get-Content (Join-Path $folder 'results.json') -Raw|ConvertFrom-Json
$checks=[Collections.Generic.List[object]]::new();$business=[Collections.Generic.List[object]]::new()
function Check($Name,$Expected,$Actual,[bool]$OK){
 $checks.Add([pscustomobject]@{Test=$Name;Expected=$Expected;Actual=$Actual;Result=$(if($OK){'PASS'}else{'FAIL'})})
 if(-not $OK){throw "$Name failed: $Actual"}
}
function Read-Sql($Sql){
 $cmd=$c.CreateCommand();$cmd.CommandText=$Sql;$cmd.CommandTimeout=180
 $adapter=[Data.SqlClient.SqlDataAdapter]::new($cmd);$data=[Data.DataSet]::new()
 try{[void]$adapter.Fill($data);return ,$data}finally{$adapter.Dispose();$cmd.Dispose()}
}
function Expect-Guard($Name,[string[]]$Arguments,$Needle){
 $p=[Diagnostics.ProcessStartInfo]::new();$p.FileName=(Get-Process -Id $PID).Path;$p.UseShellExecute=$false;$p.CreateNoWindow=$true
 $p.RedirectStandardOutput=$true;$p.RedirectStandardError=$true
 foreach($arg in @('-NoProfile','-NonInteractive','-File',(Join-Path $PSScriptRoot 'Invoke-ABenchmark.ps1'))+$Arguments){[void]$p.ArgumentList.Add($arg)}
 $child=[Diagnostics.Process]::new();$child.StartInfo=$p
 try{
  [void]$child.Start();$stdout=$child.StandardOutput.ReadToEndAsync();$stderr=$child.StandardError.ReadToEndAsync()
  if(-not $child.WaitForExit(15000)){$child.Kill();throw 'Guard test did not fail before SQL initialization.'}
  $text=$stdout.GetAwaiter().GetResult()+$stderr.GetAwaiter().GetResult()
  Check $Name "exit nonzero; $Needle" "exit=$($child.ExitCode); expected error=$($text.Contains($Needle))" ($child.ExitCode -ne 0 -and $text.Contains($Needle))
 }finally{$child.Dispose()}
}
$failure=$null;$c=$null
try{
 Check 'Complete measurement run' 'True; no failed comparisons' "$($result.Complete);$(@($result.Checks|Where-Object Result -ne PASS).Count)" ($result.Complete -and @($result.Checks|Where-Object Result -ne PASS).Count -eq 0)
 foreach($group in $result.Samples|Group-Object Dataset,Query,Variant){
  Check "$($group.Name) repetitions" (2*$result.Environment.RepetitionsPerBlock) $group.Count ($group.Count -eq 2*$result.Environment.RepetitionsPerBlock)
 }
 foreach($run in $result.Runs){
  if($run.Database -notmatch '^FitLife_A(59|63)_Bench_[A-Za-z0-9_]+$'){throw 'Only isolated benchmark databases may be validated.'}
  $b=[Data.SqlClient.SqlConnectionStringBuilder]::new();$b['Data Source']=$Server;$b['Initial Catalog']=$run.Database
  $b['Integrated Security']=$true;$b['Encrypt']=$true;$b['TrustServerCertificate']=$true
  $c=[Data.SqlClient.SqlConnection]::new($b.ConnectionString);$c.Open()
  $month=[datetime]::ParseExact($run.Month+'-01','yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture)
  $reference=([datetime]$run.ReferenceDate).ToString('yyyyMMdd')
  $prefix="DECLARE @MonthStart DATE='$($month.ToString('yyyyMMdd'))',@ReferenceDate DATE='$reference',@MaNV INT=$($run.MaNV);"
  [void](Read-Sql ($prefix+(Get-Content (Join-Path $PSScriptRoot '04_validate.sql') -Raw)))
  Check "$($run.Dataset) final integrity" 'valid' 'valid' $true
  $state=Read-Sql @'
SELECT (SELECT COUNT(*) FROM sys.key_constraints WHERE type='UQ' AND parent_object_id IN(OBJECT_ID('dbo.LICH_SU_CONG_TAC'),OBJECT_ID('dbo.HOA_HONG_CHI_NHANH'))) AS UQs,
 (SELECT COUNT(*) FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.LICH_SU_CONG_TAC') AND name='IX_A63_LSCT_Coverage') AS Candidate,
 @@TRANCOUNT AS Transactions;
'@
  $s=$state.Tables[0].Rows[0]
  Check "$($run.Dataset) approved UQs retained and candidate removed" '2;0;0' "$($s.UQs);$($s.Candidate);$($s.Transactions)" ($s.UQs -eq 2 -and $s.Candidate -eq 0 -and $s.Transactions -eq 0)
  foreach($plan in $run.Plans){
   foreach($file in $plan.Files){if(-not(Test-Path -LiteralPath (Join-Path $folder $file))){throw "Missing actual-plan file $file"}}
  }
  Check "$($run.Dataset) actual plans for all variants/workloads" '10 groups' $run.Plans.Count ($run.Plans.Count -eq 10)
  $data=Read-Sql "SELECT MaCN,NgayBatDau,NgayKetThuc FROM dbo.LICH_SU_CONG_TAC WHERE MaNV=$($run.MaNV) ORDER BY NgayBatDau;EXEC dbo.a_TinhHoaHong @Nam=$($month.Year),@Thang=$($month.Month),@MaNV=$($run.MaNV);"
  $history=@($data.Tables[0].Rows|ForEach-Object{[pscustomobject]@{MaCN=$_.MaCN;Start=([datetime]$_.NgayBatDau).ToString('yyyy-MM-dd');End=$(if($_.NgayKetThuc -is [DBNull]){$null}else{([datetime]$_.NgayKetThuc).ToString('yyyy-MM-dd')})}})
  $h=$data.Tables[1].Rows[0]
  $business.Add([pscustomobject]@{Dataset=$run.Dataset;MaNV=$run.MaNV;Sessions=$h.SoBuoi;Money=$h.TienTuBuoiHopLe;Pending=$h.SoLichCho;Provisional=$h.TamTinh;Incomplete=$h.ChuaDayDu;History=$history})
  Check "$($run.Dataset) selected PT report spans two branches" '2 groups; no abnormal sessions' "$($data.Tables[2].Rows.Count);$($h.SoBatThuong)" ($data.Tables[2].Rows.Count -eq 2 -and $h.SoBatThuong -eq 0)
  if($result.DataMode -eq 'Mock'){
   $wrong=($data.Tables[3].Rows[0].MaCN%12)+1
   try{
    [void](Read-Sql "BEGIN TRAN;UPDATE dbo.LICH_HEN_PT SET MaCN=$wrong WHERE MaLH=1;")
    $code=0
    try{[void](Read-Sql ($prefix+(Get-Content (Join-Path $PSScriptRoot '04_validate.sql') -Raw)))}catch{$ex=$_.Exception;while($ex.InnerException){$ex=$ex.InnerException};$code=$ex.Number}
    Check "$($run.Dataset) validator refuses wrong historical branch" '56308' $code ($code -eq 56308)
   }finally{[void](Read-Sql 'IF XACT_STATE()<>0 ROLLBACK;')}
   [void](Read-Sql ($prefix+(Get-Content (Join-Path $PSScriptRoot '04_validate.sql') -Raw)))
   Check "$($run.Dataset) fault fixture rolled back" 'valid; tx=0' ('valid; tx='+(Read-Sql 'SELECT @@TRANCOUNT AS N').Tables[0].Rows[0].N) ((Read-Sql 'SELECT @@TRANCOUNT AS N').Tables[0].Rows[0].N -eq 0)
  }
  $c.Dispose();$c=$null
 }
 $before=[IO.File]::ReadAllText((Join-Path $folder 'results.json'))
 Expect-Guard 'Existing evidence cannot be overwritten' @('-OutputDirectory',$folder) 'evidence is never overwritten'
 Check 'Evidence preserved after refusal' 'identical' 'identical' ($before.Equals([IO.File]::ReadAllText((Join-Path $folder 'results.json')),[StringComparison]::Ordinal))
 $unused=Join-Path $env:TEMP ('fitlife-a63-guard-'+[guid]::NewGuid().ToString('N'))
 Expect-Guard 'C mode refuses project DB and missing provenance before SQL' @('-DataMode','C','-PreparedCDatabase','ProjectDatabase','-ConfirmIsolatedC','-OutputDirectory',$unused) 'C mode requires a prepared isolated'
 Check 'C gate creates no output/database artifacts' 'False' (Test-Path $unused) (-not(Test-Path $unused))
}catch{$failure=$_.Exception.Message}
finally{
 if($c){try{[void](Read-Sql 'IF XACT_STATE()<>0 ROLLBACK;')}catch{};$c.Dispose()}
 [ordered]@{Failure=$failure;Checks=@($checks.ToArray());SelectedPTReports=@($business.ToArray());
  CIntegration=$(if($result.DataMode -eq 'Mock'){'BLOCKED: no official C handoff'}else{'Requires owner review of declared source provenance'})}|
  ConvertTo-Json -Depth 10|Set-Content (Join-Path $folder 'validation.json') -Encoding utf8
}
if($failure){throw $failure}
Write-Output "Validation: $($checks.Count) PASS; evidence $folder/validation.json"
