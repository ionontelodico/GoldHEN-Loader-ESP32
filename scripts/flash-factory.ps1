param(
    [Parameter(Mandatory = $true)]
    [string]$Port,
    [string]$FactoryImage,
    [switch]$SkipErase
)

. (Join-Path $PSScriptRoot "common.ps1")
$python = Get-VenvPython
$factory = if ($FactoryImage) {
    (Resolve-Path -LiteralPath $FactoryImage).Path
} else {
    Join-Path $ProjectRoot "dist\ps4-900-esp32s3-n16r8.factory.bin"
}

if (-not (Test-Path -LiteralPath $factory)) {
    throw "The factory image is missing. Run scripts\build.ps1 first."
}

if (-not $SkipErase) {
    & $python -m esptool --chip esp32s3 --port $Port --after no_reset erase_flash
    if ($LASTEXITCODE -ne 0) { throw "Flash erase failed." }
}

& $python -m esptool --chip esp32s3 --port $Port --baud 460800 --after no_reset write_flash 0x0 $factory
if ($LASTEXITCODE -ne 0) { throw "Factory image write failed." }

# A watchdog reset reliably exits the native USB Serial/JTAG downloader on
# boards where a regular RTS hard reset leaves the ESP32-S3 in download mode.
& $python -m esptool --chip esp32s3 --port $Port --before no_reset --after watchdog_reset --no-stub chip_id
if ($LASTEXITCODE -ne 0) { throw "The image was written, but the watchdog restart failed. Press RESET/EN once with BOOT released." }

Write-Host "ESP32 ready. Connect to PS4-900-GoldHEN and open http://10.1.1.1/" -ForegroundColor Green
