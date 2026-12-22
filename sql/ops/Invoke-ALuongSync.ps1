[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$Server,
 [Parameter(Mandatory)][string]$Database,
 [Parameter(Mandatory)][string]$LogPath
)
$ErrorActionPreference='Stop'
# Reuse reviewed log/retry code. No fake identity or branch assignment is installed.
. (Join-Path $PSScriptRoot 'Invoke-AChiNhanhSync.ps1') -FunctionsOnly
$salaryCall={
 param($Instance,$Catalog)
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
}
try{
 Invoke-AChiNhanhSync -Server $Server -Database $Database -LogPath $LogPath -SqlCall $salaryCall |
  Write-Output
}catch{Write-Error $_ -ErrorAction Continue;exit 1}
