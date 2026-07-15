param(
    [Parameter(Mandatory = $true)]
    [string]$Port
)

. (Join-Path $PSScriptRoot "common.ps1")
$python = Get-VenvPython

Write-Host "Leaving download mode on $Port via watchdog reset (no flash data will be written)..." -ForegroundColor Cyan
& $python -m esptool --chip esp32s3 --port $Port --before no_reset --after watchdog_reset --no-stub chip_id
if ($LASTEXITCODE -ne 0) {
    throw "Startup failed. Unplug USB for 5 seconds, then reconnect it without pressing BOOT."
}

Write-Host "Watchdog restart sent. Wait 10 seconds, then look for the PS4-900-GoldHEN network." -ForegroundColor Green
