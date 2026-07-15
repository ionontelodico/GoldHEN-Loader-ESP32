$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot

function Get-PlatformIo {
    $candidates = @(
        (Join-Path $ProjectRoot ".venv\Scripts\pio.exe"),
        (Join-Path $ProjectRoot ".venv/bin/pio")
    )
    foreach ($local in $candidates) {
        if (Test-Path -LiteralPath $local) {
            return $local
        }
    }

    $global = Get-Command pio -ErrorAction SilentlyContinue
    if ($global) {
        return $global.Source
    }

    throw "PlatformIO was not found. Run scripts\setup.ps1 first."
}

function Get-VenvPython {
    $candidates = @(
        (Join-Path $ProjectRoot ".venv\Scripts\python.exe"),
        (Join-Path $ProjectRoot ".venv/bin/python")
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }

    throw "The project Python environment was not found. Run scripts\setup.ps1 first."
}
