function Invoke-AChiNhanhSync {
 [CmdletBinding()]
 param(
  [Parameter(Mandatory)][string]$Server,
  [Parameter(Mandatory)][string]$Database,
  [Parameter(Mandatory)][string]$LogPath,
  # Injection points for isolated operation tests; command-line entry uses defaults only.
  [scriptblock]$SqlCall,
  [ValidateRange(1,4)][int]$MaxAttempts=4,
  [scriptblock]$Delay = { param($Seconds) Start-Sleep -Seconds $Seconds }
 )
 if (-not $SqlCall) {
  $SqlCall = {
   param($Instance,$Catalog)
   Add-Type -AssemblyName System.Data
   $builder=[System.Data.SqlClient.SqlConnectionStringBuilder]::new()
   $builder['Data Source']=$Instance; $builder['Initial Catalog']=$Catalog
   $builder['Integrated Security']=$true; $builder['Encrypt']=$true
   # Certificate validation stays enabled. Provision a trusted SQL Server certificate.
   $builder['TrustServerCertificate']=$false
   $builder['Connect Timeout']=15
   $connection=[System.Data.SqlClient.SqlConnection]::new($builder.ConnectionString)
   try {
    $connection.Open()
    $command=$connection.CreateCommand()
    $command.CommandText='dbo.a_DongBoChiNhanh'
    $command.CommandType=[System.Data.CommandType]::StoredProcedure
    $command.CommandTimeout=120
    $reader=$command.ExecuteReader()
    try {
     if (-not $reader.Read()) { throw 'Synchronization procedure returned no status.' }
     [pscustomobject]@{Date=$reader.GetDateTime(0).ToString('yyyy-MM-dd');Changed=$reader.GetInt32(1)}
    } finally { $reader.Dispose(); $command.Dispose() }
   } finally { $connection.Dispose() }
  }
 }
 $directory=Split-Path -Parent ([IO.Path]::GetFullPath($LogPath))
 if (-not (Test-Path -LiteralPath $directory)) { throw 'Provision log directory and ACL before running.' }
 $runId=[guid]::NewGuid().ToString()
 $zone=[TimeZoneInfo]::FindSystemTimeZoneById('SE Asia Standard Time')
 # Verify logging works before invoking a write procedure.
 $started=[DateTimeOffset]::UtcNow
 $base=@{RunId=$runId;Server=$Server;Database=$Database;StartedUtc=$started.ToString('o')}
 ($base + @{Status='Started';LocalTime=[TimeZoneInfo]::ConvertTime($started,$zone).ToString('o')}) |
  ConvertTo-Json -Compress | Add-Content -LiteralPath $LogPath -Encoding utf8
 for ($attempt=1; $attempt -le $MaxAttempts; $attempt++) {
  $status='Failed'; $changed=$null; $day=$null; $code=$null; $message=$null; $retry=$false
  try {
   $answer=& $SqlCall $Server $Database
   $changed=$answer.Changed; $day=$answer.Date; $status='Succeeded'
  } catch {
   $exception=$_.Exception
   while ($exception.InnerException -and
          -not $exception.PSObject.Properties['Number'] -and
          -not $exception.Data.Contains('SqlNumber')) {
    $exception=$exception.InnerException
   }
   if ($exception.PSObject.Properties['Number']) { $code=[int]$exception.Number }
   elseif ($exception.Data.Contains('SqlNumber')) { $code=[int]$exception.Data['SqlNumber'] }
   $message=$exception.Message
   $retry=($code -in @(1205,-2,51301,52003,53,64,233,10053,10054,10060)) -and $attempt -lt $MaxAttempts
  }
  $now=[DateTimeOffset]::UtcNow
  # If logging fails after SQL committed, fail the run; replay is safe (idempotent procedure).
  ($base + @{Attempt=$attempt;Status=$status;FinishedUtc=$now.ToString('o');
    LocalTime=[TimeZoneInfo]::ConvertTime($now,$zone).ToString('o');BusinessDate=$day;
    Changed=$changed;ErrorNumber=$code;Error=$message;Retry=$retry}) |
    ConvertTo-Json -Compress | Add-Content -LiteralPath $LogPath -Encoding utf8
  if ($status -eq 'Succeeded') { return $answer }
  if (-not $retry) { throw "Synchronization failed: SQL $code; $message" }
  & $Delay 60
 }
}

Export-ModuleMember -Function Invoke-AChiNhanhSync
