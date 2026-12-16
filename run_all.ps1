# Reproducible run of the coursework database "Oilfield equipment failures"
# Usage: cd oilfield-failure-db; .\run_all.ps1
# Requires: Docker Desktop (running), PowerShell 5+

# Do NOT use "Stop" - docker writes normal messages to stderr
$ErrorActionPreference = "Continue"

$Container = "oilfield_db"
$User      = "student"
$Db        = "oilfield"
$Root      = $PSScriptRoot

Set-Location $Root

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host " Coursework: oilfield equipment failures DB" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# 1. Rebuild container (down -v -> up -d)
Write-Host "[1/7] Rebuilding container (docker compose down -v -> up -d)..." -ForegroundColor Yellow
docker compose down -v 2>&1 | Out-Null
docker compose up -d
if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: docker compose up failed" -ForegroundColor Red; exit 1 }

# 2. Wait for PostgreSQL (up to 60 seconds)
Write-Host "[2/7] Waiting for PostgreSQL..." -ForegroundColor Yellow
$ready = $false
for ($i = 0; $i -lt 60; $i++) {
    docker exec $Container pg_isready -U $User -d $Db 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "      PostgreSQL is ready (after $i sec.)" -ForegroundColor Green
        $ready = $true
        break
    }
    Start-Sleep -Seconds 1
}
if (-not $ready) { Write-Host "ERROR: PostgreSQL did not start in 60 seconds. Check: docker logs $Container" -ForegroundColor Red; exit 1 }

# 3. Verify DDL (9 core tables + function calc_cost_per_hour)
Write-Host "[3/7] Verifying DDL (9 core tables + function calc_cost_per_hour)..." -ForegroundColor Yellow
$tables = docker exec $Container psql -U $User -d $Db -t -A -c "SELECT count(*) FROM pg_tables WHERE schemaname = 'oilfield';" 2>&1 | Select-Object -Last 1
if ([int]$tables -lt 9) {
    Write-Host "ERROR: DDL did not run: tables in oilfield = $tables (expected >= 9). See: docker logs $Container" -ForegroundColor Red
    exit 1
}
Write-Host "      Tables in oilfield: $tables" -ForegroundColor Green

$func = docker exec $Container psql -U $User -d $Db -t -A -c "SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'oilfield' AND p.proname = 'calc_cost_per_hour';" 2>&1 | Select-Object -Last 1
if ([int]$func -lt 1) {
    Write-Host "ERROR: Function calc_cost_per_hour not created. Check ddl/04_functions.sql" -ForegroundColor Red
    exit 1
}
Write-Host "      Function calc_cost_per_hour: created" -ForegroundColor Green

# 4. Load data (data/01_generate_data.sql)
Write-Host "[4/7] Loading data (data/01_generate_data.sql)..." -ForegroundColor Yellow
docker cp ".\data\01_generate_data.sql" "${Container}:/tmp/01_generate_data.sql"
docker exec -i $Container psql -U $User -d $Db -f /tmp/01_generate_data.sql 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: data load failed" -ForegroundColor Red; exit 1 }

$failCnt = docker exec $Container psql -U $User -d $Db -t -A -c "SELECT count(*) FROM oilfield.failures;" 2>&1 | Select-Object -Last 1
Write-Host "      failures: $failCnt rows" -ForegroundColor Green

# 5. Business questions (queries/q1..q5)
Write-Host "[5/7] Business questions (queries/q1..q5)..." -ForegroundColor Yellow
$queries = @(
    "q1_top_wells",
    "q2_cause_groups",
    "q3_mttr_by_type",
    "q4_monthly_dynamics",
    "q5_repeat_failures"
)
foreach ($q in $queries) {
    Write-Host "      --- $q ---" -ForegroundColor DarkGray
    docker cp ".\queries\$q.sql" "${Container}:/tmp/$q.sql"
    docker exec -i $Container psql -U $User -d $Db -f "/tmp/$q.sql" 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: queries/$q.sql" -ForegroundColor Red; exit 1 }
}

# 6. Kimball mart (mart/01..03)
Write-Host "[6/7] Kimball mart (mart/01..03)..." -ForegroundColor Yellow
$marts = @("01_dimensions", "02_fact", "03_explain")
foreach ($m in $marts) {
    Write-Host "      --- mart/$m ---" -ForegroundColor DarkGray
    docker cp ".\mart\$m.sql" "${Container}:/tmp/$m.sql"
    docker exec -i $Container psql -U $User -d $Db -f "/tmp/$m.sql" 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: mart/$m.sql" -ForegroundColor Red; exit 1 }
}

$factCnt = docker exec $Container psql -U $User -d $Db -t -A -c "SELECT count(*) FROM oilfield.fact_failures;" 2>&1 | Select-Object -Last 1
Write-Host "      fact_failures: $factCnt rows" -ForegroundColor Green

# 7. Function tests (queries/q6_function_tests.sql)
Write-Host "[7/7] Function tests (queries/q6_function_tests.sql)..." -ForegroundColor Yellow
docker cp ".\queries\q6_function_tests.sql" "${Container}:/tmp/q6_function_tests.sql"
docker exec -i $Container psql -U $User -d $Db -f /tmp/q6_function_tests.sql 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: queries/q6_function_tests.sql" -ForegroundColor Red; exit 1 }

# Done
Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host " Done. All steps completed without errors." -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "Manual check:" -ForegroundColor Cyan
Write-Host "  docker exec -it $Container psql -U $User -d $Db -c '\dt oilfield.*'"
Write-Host "  docker exec -it $Container psql -U $User -d $Db -c 'SELECT count(*) FROM oilfield.failures;'"
Write-Host "  docker exec -it $Container psql -U $User -d $Db -c 'SELECT count(*) FROM oilfield.fact_failures;'"
Write-Host ""
Write-Host "DBeaver: localhost:5432 / oilfield / student / student" -ForegroundColor Cyan
Write-Host ""