[CmdletBinding()]
param(
 [string]$Server, [string]$Database, [string]$LogPath,
 [switch]$FunctionsOnly
)
$ErrorActionPreference='Stop'

# Functions live in an isolated module; importing it never runs a synchronization.
Import-Module (Join-Path $PSScriptRoot 'AChiNhanhSync.Functions.psm1') -Force

if (-not $FunctionsOnly) {
 if (-not $Server -or -not $Database -or -not $LogPath) { throw 'Supply Server, Database and LogPath.' }
 try { Invoke-AChiNhanhSync -Server $Server -Database $Database -LogPath $LogPath | Write-Output }
 catch { Write-Error $_ -ErrorAction Continue; exit 1 }
}
