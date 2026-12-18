
# =========================================
# Workflow Orchestration: 
# Execute Silver Layer Data Load
# =========================================

try {
    # Get project root directory
    $ProjectRoot = $PSScriptRoot

    # Change working directory to project root
    Set-Location $ProjectRoot

    Write-Host "Starting Silver Layer Data Load..." -ForegroundColor Cyan

    # Execute PostgreSQL script
    psql -U postgres -d dwh_1 -v ON_ERROR_STOP=1 -f "scripts/silver/load_silver.sql"

    # Check PostgreSQL execution status
    if ($LASTEXITCODE -ne 0) {
        throw "Silver loading failed with exit code $LASTEXITCODE"
    }

    Write-Host "Silver Loading completed successfully!" -ForegroundColor Green
}
catch {
    Write-Host "Error occurred during Silver Layer Loading!" -ForegroundColor Red
    Write-Host "Error Details: $_" -ForegroundColor Red
    exit 1
}
finally {
    Write-Host "Silver Layer execution process finished."
}