<#
.SYNOPSIS
    Re-runs only the pure-SQL ETL stage (dimensions + fact) against an
    already-loaded source.
#>

[CmdletBinding()]
param(
    [string] $EnvFile = (Join-Path $PSScriptRoot '..' | Join-Path -ChildPath '.env')
)

$ErrorActionPreference = 'Stop'
Set-Location (Resolve-Path (Join-Path $PSScriptRoot '..'))

if (Test-Path $EnvFile) {
    Get-Content $EnvFile | ForEach-Object {
        if ($_ -match '^\s*([^#=]+)=(.*)$') {
            [Environment]::SetEnvironmentVariable($matches[1].Trim(), $matches[2].Trim(), 'Process')
        }
    }
}
$dbUser = $env:DB_USER     ;  if (-not $dbUser) { $dbUser = 'aid'   }
$dbPass = $env:DB_PASSWORD ;  if (-not $dbPass) { $dbPass = 'aidpw' }
$dbPort = $env:DB_PORT     ;  if (-not $dbPort) { $dbPort = '3306'  }

$files = @(
    'sql/etl/01_load_dim_location.sql',
    'sql/etl/02_load_dim_time.sql',
    'sql/etl/03_load_dim_property.sql',
    'sql/etl/04_load_fact_sales.sql'
)
foreach ($f in $files) {
    Write-Host " -> $f" -ForegroundColor Cyan
    Get-Content $f -Raw | & mysql --local-infile=1 -h 127.0.0.1 -P $dbPort -u $dbUser "-p$dbPass" uk_ppd_dw
    if ($LASTEXITCODE -ne 0) { throw "mysql failed on $f" }
}
Write-Host "ETL done." -ForegroundColor Green
