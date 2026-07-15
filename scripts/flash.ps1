param(
    [Parameter(Mandatory = $true)]
    [string]$Port,
    [switch]$Erase
)

. (Join-Path $PSScriptRoot "common.ps1")
$pio = Get-PlatformIo
Set-Location $ProjectRoot

if ($Erase) {
    & $pio run -e esp32s3_n16r8 -t erase --upload-port $Port
    if ($LASTEXITCODE -ne 0) { throw "Flash erase failed." }
}

& $pio run -e esp32s3_n16r8 -t upload --upload-port $Port
if ($LASTEXITCODE -ne 0) { throw "Firmware upload failed." }

& $pio run -e esp32s3_n16r8 -t uploadfs --upload-port $Port
if ($LASTEXITCODE -ne 0) { throw "LittleFS upload failed." }

Write-Host "Flash complete. Connect a device to PS4-900-GoldHEN and open http://10.1.1.1/" -ForegroundColor Green
