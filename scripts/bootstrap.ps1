<#
.SYNOPSIS
    End-to-end pipeline runner for Windows / PowerShell 7.

.DESCRIPTION
    1. Brings up the MySQL docker-compose service.
    2. Builds the source schema `uk_ppd`.
    3. Loads pp-2025.csv (and pp-2024.csv if present) via LOAD DATA
       LOCAL INFILE.
    4. Builds the DW schema `uk_ppd_dw`.
    5. Runs the pure-SQL ETL to populate every dimension and the fact.
    6. Prints the sanity-check KPIs.

.EXAMPLE
    pwsh -File scripts/bootstrap.ps1
#>

[CmdletBinding()]
param(
    [string] $EnvFile = (Join-Path $PSScriptRoot '..' | Join-Path -ChildPath '.env'),
    [switch] $SkipDocker,
    [switch] $SkipLoad
)

$ErrorActionPreference = 'Stop'
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
Set-Location $repoRoot

# ---------- env ---------------------------------------------------------
if (Test-Path $EnvFile) {
    Get-Content $EnvFile | ForEach-Object {
        if ($_ -match '^\s*([^#=]+)=(.*)$') {
            [Environment]::SetEnvironmentVariable($matches[1].Trim(), $matches[2].Trim(), 'Process')
        }
    }
} else {
    Write-Warning "No .env found at $EnvFile - using defaults"
}
$dbUser = $env:DB_USER         ;  if (-not $dbUser) { $dbUser = 'aid'   }
$dbPass = $env:DB_PASSWORD     ;  if (-not $dbPass) { $dbPass = 'aidpw' }
$dbPort = $env:DB_PORT         ;  if (-not $dbPort) { $dbPort = '3306'  }

function Invoke-MySQL {
    param([string] $File, [string] $Database = '')
    Write-Host "  -> running $File" -ForegroundColor DarkGray
    $args = @(
        '--local-infile=1',
        "-h", '127.0.0.1',
        "-P", $dbPort,
        "-u", $dbUser,
        "-p$dbPass"
    )
    if ($Database) { $args += $Database }
    Get-Content $File -Raw | & mysql @args
    if ($LASTEXITCODE -ne 0) { throw "mysql failed on $File" }
}

# ---------- 1. docker --------------------------------------------------
if (-not $SkipDocker) {
    Write-Host "[1/5] Starting docker stack..." -ForegroundColor Cyan
    docker compose -f docker/docker-compose.yml --env-file $EnvFile up -d | Out-Host
    Write-Host "      waiting for MySQL to be healthy..." -ForegroundColor DarkGray
    $retries = 30
    while ($retries -gt 0) {
        $status = (docker inspect -f '{{.State.Health.Status}}' aid-mysql 2>$null)
        if ($status -eq 'healthy') { break }
        Start-Sleep -Seconds 2
        $retries--
    }
    if ($retries -eq 0) { throw "MySQL never became healthy" }
}

# ---------- 2. source --------------------------------------------------
Write-Host "[2/5] Creating source schema..." -ForegroundColor Cyan
Invoke-MySQL 'sql/01_source_schema.sql'

# ---------- 3. load CSVs ----------------------------------------------
if (-not $SkipLoad) {
    if (Test-Path 'data/pp-2025.csv') {
        Write-Host "[3/5] Loading pp-2025.csv..." -ForegroundColor Cyan
        Invoke-MySQL 'sql/02_load_2025.sql' 'uk_ppd'
    } else {
        Write-Warning "data/pp-2025.csv not found - skipping 2025 load"
    }
    if (Test-Path 'data/pp-2024.csv') {
        Write-Host "      Appending pp-2024.csv..." -ForegroundColor Cyan
        Invoke-MySQL 'sql/03_load_2024_append.sql' 'uk_ppd'
    }
}

# ---------- 4. DW schema -----------------------------------------------
Write-Host "[4/5] Building DW star schema..." -ForegroundColor Cyan
Invoke-MySQL 'sql/10_dw_schema.sql'

# ---------- 5. ETL -----------------------------------------------------
Write-Host "[5/5] Running pure-SQL ETL..." -ForegroundColor Cyan
Invoke-MySQL 'sql/etl/01_load_dim_location.sql' 'uk_ppd_dw'
Invoke-MySQL 'sql/etl/02_load_dim_time.sql'     'uk_ppd_dw'
Invoke-MySQL 'sql/etl/03_load_dim_property.sql' 'uk_ppd_dw'
Invoke-MySQL 'sql/etl/04_load_fact_sales.sql'   'uk_ppd_dw'

# ---------- Sanity checks ----------------------------------------------
Write-Host ""
Write-Host "=== DW vs source sanity check ===" -ForegroundColor Green
Invoke-MySQL 'sql/analysis/dw_vs_source_sanity_check.sql'

Write-Host ""
Write-Host "=== Yearly KPIs ===" -ForegroundColor Green
Invoke-MySQL 'sql/analysis/kpi_yearly_totals.sql' 'uk_ppd_dw'

Write-Host ""
Write-Host "Done." -ForegroundColor Green
