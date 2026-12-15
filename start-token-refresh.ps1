# start-token-refresh.ps1

$Python = "C:\Program Files\Python313\python.exe"
$Script = "$env:USERPROFILE\Documents\Tools\token-generator\refresh_token.py"
$StorageState = "$env:USERPROFILE\Documents\Temporary\FIG_Storage_State\test_storage_state.json"
$Refresh = "insight"

Write-Host "Starting token refresh ($Refresh)..."

& $Python $Script $StorageState $Refresh

exit $LASTEXITCODE
