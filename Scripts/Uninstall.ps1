$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot 'manage.py'
if (Get-Command py.exe -ErrorAction SilentlyContinue) {
    & py.exe -3 -X utf8 $scriptPath Uninstall
} else {
    & python -X utf8 $scriptPath Uninstall
}
if ($LASTEXITCODE -ne 0) { throw 'Personal learning Uninstall failed' }
