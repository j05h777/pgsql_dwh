
# =========================================
# Workflow Orchestration: 
# Execute Bronze Layer Data Load
# =========================================

# Get project root directory
$ProjectRoot = $PSScriptRoot

# Change working directory to project root
Set-Location $ProjectRoot

# Execute PostgreSQL script
psql -U postgres -d dwh_1 -v ON_ERROR_STOP=1 -f "scripts/bronze/load_bronze.sql"

# Check execution status
if ($LASTEXITCODE -ne 0) {
    Write-Host "Bronze loading failed!" -ForegroundColor Red
    exit $LASTEXITCODE
}

Write-Host "Bronze loading completed successfully!" -ForegroundColor Green
