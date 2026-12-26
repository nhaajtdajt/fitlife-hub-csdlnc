[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$Server,
 [Parameter(Mandatory)][string]$Database,
 [Parameter(Mandatory)][string]$LogPath,
 # Optional operator/test hooks; scheduled production invocation uses neither.
 [scriptblock]$SqlCall,
 [scriptblock]$Delay={param($Seconds) Start-Sleep -Seconds $Seconds},
 [ValidateRange(1,3)][int]$MaxAttempts=3
)
$ErrorActionPreference='Stop'
# Reuse reviewed log/retry code. No fake identity or branch assignment is installed.
Import-Module (Join-Path $PSScriptRoot 'AChiNhanhSync.Functions.psm1') -Force
$salaryCall=if($SqlCall){$SqlCall}else{{
 param($Instance,$Catalog)
 Add-Type -AssemblyName System.Data
 $b=[System.Data.SqlClient.SqlConnectionStringBuilder]::new()
 $b['Data Source']=$Instance;$b['Initial Catalog']=$Catalog
 $b['Integrated Security']=$true;$b['Encrypt']=$true;$b['TrustServerCertificate']=$false
 $c=[System.Data.SqlClient.SqlConnection]::new($b.ConnectionString)
 try{
  $c.Open();$cmd=$c.CreateCommand();$cmd.CommandTimeout=120
  # NT24 must provision a trusted service-session initializer for this DB principal.
  # It must not allow a request parameter to select a user/role/branch.
  $cmd.CommandText="EXEC dbo.nt24_InitializeSalaryService; EXEC dbo.a_DongBoLuongHienTai;"
  $reader=$cmd.ExecuteReader()
  try{
   if(-not $reader.Read()){throw 'Salary sync returned no status.'}
   [pscustomobject]@{Date=$reader.GetDateTime(0).ToString('yyyy-MM-dd');Changed=$reader.GetInt32(1)}
  }finally{$reader.Dispose();$cmd.Dispose()}
 }finally{$c.Dispose()}
}}
try{
 Invoke-AChiNhanhSync -Server $Server -Database $Database -LogPath $LogPath -SqlCall $salaryCall -Delay $Delay -MaxAttempts $MaxAttempts |
  Write-Output
}catch{Write-Error $_ -ErrorAction Continue;exit 1}
