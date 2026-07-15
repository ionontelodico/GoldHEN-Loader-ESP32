param(
    [string]$GoldHen
)

. (Join-Path $PSScriptRoot "common.ps1")
$pio = Get-PlatformIo
Set-Location $ProjectRoot
$embeddedPayload = Join-Path $ProjectRoot "data\goldhen.bin"
$cachedFilesystem = Join-Path $ProjectRoot ".pio\build\esp32s3_n16r8\littlefs.bin"
$privateBuild = -not [string]::IsNullOrWhiteSpace($GoldHen)
$removeEmbeddedPayload = $false

try {
    if (Test-Path -LiteralPath $embeddedPayload) {
        throw "data\goldhen.bin already exists. Move it outside data/ and pass that external path with -GoldHen."
    }

    if ($privateBuild) {
        $source = (Resolve-Path -LiteralPath $GoldHen).Path
        $size = (Get-Item -LiteralPath $source).Length
        if ($size -lt 65536 -or $size -gt 4194304) {
            throw "The GoldHEN file must be between 64 KiB and 4 MiB."
        }
        Copy-Item -LiteralPath $source -Destination $embeddedPayload -Force
        $removeEmbeddedPayload = $true
        Write-Host "Embedded GoldHEN payload: $size bytes" -ForegroundColor Cyan
    }

    # Always force a fresh filesystem image so a stale private cache can never
    # leak into a later public build.
    if (Test-Path -LiteralPath $cachedFilesystem) {
        Remove-Item -LiteralPath $cachedFilesystem -Force
    }

    & $pio run -e esp32s3_n16r8
    if ($LASTEXITCODE -ne 0) { throw "Firmware build failed." }

    & $pio run -e esp32s3_n16r8 -t buildfs
    if ($LASTEXITCODE -ne 0) { throw "LittleFS image build failed." }

    $build = Join-Path $ProjectRoot ".pio\build\esp32s3_n16r8"
    $distBase = Join-Path $ProjectRoot "dist"
    $dist = if ($privateBuild) { Join-Path $distBase "private" } else { $distBase }
    New-Item -ItemType Directory -Force $dist | Out-Null

    $artifacts = @("bootloader.bin", "partitions.bin", "firmware.bin", "littlefs.bin")
    foreach ($name in $artifacts) {
        Copy-Item -LiteralPath (Join-Path $build $name) -Destination (Join-Path $dist $name) -Force
    }

    $userProfile = [Environment]::GetFolderPath("UserProfile")
    $pioCore = if ($env:PLATFORMIO_CORE_DIR) { $env:PLATFORMIO_CORE_DIR } else { Join-Path $userProfile ".platformio" }
    $bootAppSource = Join-Path $pioCore "packages\framework-arduinoespressif32\tools\partitions\boot_app0.bin"
    $bootAppDestination = Join-Path $dist "boot_app0.bin"
    Copy-Item -LiteralPath $bootAppSource -Destination $bootAppDestination -Force
    $artifacts += "boot_app0.bin"

    $venvPython = Get-VenvPython
    $factoryName = if ($privateBuild) {
        "ps4-900-esp32s3-n16r8.private.factory.bin"
    } else {
        "ps4-900-esp32s3-n16r8.factory.bin"
    }
    $factoryPath = Join-Path $dist $factoryName
    & $venvPython -m esptool --chip esp32s3 merge_bin -o $factoryPath --flash_mode dio --flash_freq 80m --flash_size 16MB `
        0x0 (Join-Path $dist "bootloader.bin") `
        0x8000 (Join-Path $dist "partitions.bin") `
        0xe000 $bootAppDestination `
        0x10000 (Join-Path $dist "firmware.bin") `
        0x410000 (Join-Path $dist "littlefs.bin")
    if ($LASTEXITCODE -ne 0) { throw "Factory image creation failed." }
    $artifacts += $factoryName

    $hashLines = foreach ($name in $artifacts) {
        $hash = (Get-FileHash -LiteralPath (Join-Path $dist $name) -Algorithm SHA256).Hash.ToLowerInvariant()
        "$hash  $name"
    }
    $hashLines | Set-Content -LiteralPath (Join-Path $dist "SHA256SUMS.txt") -Encoding ascii

    Write-Host "Artifacts are ready in $dist" -ForegroundColor Green
} finally {
    if ($removeEmbeddedPayload -and (Test-Path -LiteralPath $embeddedPayload)) {
        Remove-Item -LiteralPath $embeddedPayload -Force
        Write-Host "Removed the temporary embedded payload from data/." -ForegroundColor DarkGray
    }
    if ($privateBuild -and (Test-Path -LiteralPath $cachedFilesystem)) {
        Remove-Item -LiteralPath $cachedFilesystem -Force
        Write-Host "Removed the cached private LittleFS image." -ForegroundColor DarkGray
    }
}
