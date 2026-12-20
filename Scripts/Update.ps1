$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot 'manage.py'
if (Get-Command py.exe -ErrorAction SilentlyContinue) {
    & py.exe -3 -X utf8 $scriptPath Update
} else {
    & python -X utf8 $scriptPath Update
}
if ($LASTEXITCODE -ne 0) { throw 'Personal learning Update failed' }
