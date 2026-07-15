$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$Venv = Join-Path $ProjectRoot ".venv"

if (-not (Test-Path -LiteralPath $Venv)) {
    $pythonArgs = @()
    $python = Get-Command python -ErrorAction SilentlyContinue
    if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
    if (-not $python) {
        $python = Get-Command py -ErrorAction Stop
        $pythonArgs = @("-3")
    }
    & $python.Source @pythonArgs -m venv $Venv
    if ($LASTEXITCODE -ne 0) { throw "Unable to create the Python virtual environment." }
}

$VenvPython = @(
    (Join-Path $Venv "Scripts\python.exe"),
    (Join-Path $Venv "bin/python")
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $VenvPython) { throw "The virtual-environment Python executable was not found." }

& $VenvPython -m pip install --upgrade "pip<27"
if ($LASTEXITCODE -ne 0) { throw "Unable to update pip." }
& $VenvPython -m pip install -r (Join-Path $ProjectRoot "requirements-build.txt")
if ($LASTEXITCODE -ne 0) { throw "Unable to install the build dependencies." }

Write-Host "PlatformIO is ready in $Venv" -ForegroundColor Green
