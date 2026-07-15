# ESP32-S3 N16R8 Offline Host for PS4 9.00

An offline Wi-Fi host for **PS4 firmware 9.00**, built for the **ESP32-S3-WROOM-1-N16R8** module (16 MB flash, 8 MB PSRAM). It serves PSFree + Lapse from LittleFS and loads a user-supplied GoldHEN payload after a successful exploit.

> [!IMPORTANT]
> GoldHEN is not included in this repository or in public factory images. Obtain it from the [official SiSTRo page](https://ko-fi.com/SiSTRo/shop) and upload your own compatible `.bin` file through the local portal.

This project is intended for homebrew and research on hardware you own. It does not provide Internet access, console updates, games, or copyrighted payloads.

## Features

- Fully offline access point, DNS redirection, and captive portal at `http://10.1.1.1/`
- PSFree + Lapse hosted directly from the ESP32
- Persistent GoldHEN upload, replacement, and deletion through the browser
- Automatic payload launch after a successful kernel exploit
- Runtime status for flash, PSRAM, filesystem use, and payload presence
- Single 16 MB factory image plus separate firmware and LittleFS images
- Conservative DIO flash profile verified on hardware that boot-looped in QIO mode
- No USB mass-storage emulation and no `exfathax` USB drive requirement

## Tested hardware and defaults

| Item | Value |
| --- | --- |
| Module | ESP32-S3-WROOM-1-N16R8 |
| Flash | 16 MB Quad flash, operated in DIO mode at 80 MHz |
| PSRAM | 8 MB Octal PSRAM |
| USB | Native USB Serial/JTAG |
| Wi-Fi SSID | `PS4-900-GoldHEN` |
| Wi-Fi password | `goldhen900` |
| Portal | `http://10.1.1.1/` |
| Target console firmware | PS4 9.00 |

The default Wi-Fi password is public and the HTTP API has no additional authentication. Change the SSID and password in [`include/config.h`](include/config.h) before building if the device will be used where untrusted clients are nearby.

## Quick start

Windows PowerShell is the tested host environment. Python 3 and a USB data cable are required.

1. Clone or download this repository and open PowerShell in its root directory.
2. Install the pinned build tools and create the images:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\scripts\setup.ps1
   .\scripts\build.ps1
   ```

3. Connect the ESP32-S3 and find its port in Device Manager, for example `COM5`.
4. Erase and flash the verified factory image:

   ```powershell
   .\scripts\flash-factory.ps1 -Port COM5
   ```

5. Wait about 10 seconds, then connect a phone or computer to `PS4-900-GoldHEN` using password `goldhen900`.
6. Open `http://10.1.1.1/`.

If automatic download mode fails, hold **BOOT**, press and release **RESET/EN**, release **BOOT**, and repeat the flash command. If the board remains in `DOWNLOAD(USB/UART0)` after flashing, run:

```powershell
.\scripts\start-firmware.ps1 -Port COM5
```

That recovery command uses the ESP32-S3 watchdog to leave download mode and does not write flash data.

## Upload and keep GoldHEN permanently

1. Obtain your compatible GoldHEN `.bin` file from its official author while connected to the Internet.
2. Connect your phone or computer to `PS4-900-GoldHEN`.
3. Open `http://10.1.1.1/`, select the file, and choose **Upload / replace**.
4. Confirm that the portal reports **GoldHEN ready**.

The uploaded file is stored as `/goldhen.bin` in LittleFS and survives power cycles and normal firmware restarts. It is removed only when you delete it from the portal, erase the flash, overwrite LittleFS, or flash a factory image that does not contain it.

To embed a private payload directly into your own factory image:

```powershell
.\scripts\build.ps1 -GoldHen "C:\path\to\goldhen.bin"
```

Keep the source payload outside `data/`. The build script stages it only for that build and removes it from `data/` afterward, reducing the risk of committing it accidentally. It also forces a fresh LittleFS image and deletes the private filesystem cache when the build ends. `data/goldhen.bin` is ignored by Git as an additional safeguard.

Private outputs are isolated under `dist/private/` and use a `.private.factory.bin` filename. To flash that private image explicitly:

```powershell
.\scripts\flash-factory.ps1 -Port COM5 -FactoryImage ".\dist\private\ps4-900-esp32s3-n16r8.private.factory.bin"
```

## Configure and run on PS4

1. Confirm **Settings > System > System Information** reports firmware **9.00**.
2. Open **Settings > Network > Set Up Internet Connection > Use Wi-Fi**.
3. Select `PS4-900-GoldHEN` and enter `goldhen900`.
4. Use automatic IP and DNS settings, do not specify a DHCP host name, and do not use a proxy.
5. An Internet-test failure is expected because this access point is intentionally offline.
6. Open the PS4 browser and visit `http://10.1.1.1/`.
7. Select **Launch PSFree + Lapse + GoldHEN** and keep the page open.

GoldHEN must be launched again after a cold boot. Exploit chains are not perfectly deterministic; if the browser stalls or the console restarts, power the console off completely and try again.

## Build outputs

`scripts/build.ps1` creates these files in the ignored `dist/` directory:

| File | Purpose |
| --- | --- |
| `ps4-900-esp32s3-n16r8.factory.bin` | Complete image, flashed at `0x0` |
| `bootloader.bin` | ESP32-S3 bootloader |
| `partitions.bin` | Custom 16 MB partition table |
| `boot_app0.bin` | Arduino boot helper |
| `firmware.bin` | Application image, flashed at `0x10000` |
| `littlefs.bin` | Portal and exploit files, flashed at `0x410000` |
| `SHA256SUMS.txt` | SHA-256 checksums for all generated images |

To flash the application and filesystem separately:

```powershell
.\scripts\flash.ps1 -Port COM5 -Erase
```

Public release images should be generated by the GitHub Actions workflow so they cannot contain a local `data/goldhen.bin`.

## Flash layout

| Partition | Offset | Size | Purpose |
| --- | ---: | ---: | --- |
| NVS | `0x9000` | 20 KiB | ESP32 non-volatile settings |
| Factory app | `0x10000` | 4 MiB | Host firmware |
| LittleFS | `0x410000` | 11.875 MiB | Portal, exploit source, and optional private payload |
| Core dump | `0xFF0000` | 64 KiB | Crash diagnostics |

## Troubleshooting

- A healthy boot log shows `mode:DIO`, three `load` entries, `entry`, and then `SSID: PS4-900-GoldHEN` at 115200 baud.
- The tested carrier repeatedly reset while loading a QIO bootloader. The repository therefore defaults to `dio_opi`: DIO flash plus Octal PSRAM.
- The portal should report approximately 16 MiB flash and 8 MiB PSRAM.
- The firmware does not control the board's green LED. Use the SSID and serial log as the reliable status indicators.
- `DOWNLOAD(USB/UART0)` or `waiting for download` means the ROM downloader is active. Release **BOOT** and press **RESET/EN** once, or use `scripts/start-firmware.ps1`.
- The COM port may disappear briefly or return with a different number after reset.
- A charge-only USB cable can power the LED while providing no serial connection; use a known USB data cable.

## Repository layout

- `src/` and `include/`: ESP32 firmware and configuration
- `data/`: LittleFS portal and served PSFree/Lapse source
- `scripts/`: reproducible setup, build, flash, and recovery commands
- `partitions_16mb.csv`: custom N16R8 flash layout
- `SOURCES.md`: pinned upstream commits, hashes, and toolchain versions
- `.github/workflows/build.yml`: payload-free CI build and artifact validation

## Licensing

Original ESP32 host code, scripts, and project configuration are licensed under the top-level [MIT License](LICENSE). Vendored and modified PSFree/Lapse files under `data/exploit/` remain **AGPL-3.0-or-later** and include their own [license](data/exploit/LICENSE). Font licensing is preserved under `data/exploit/fonts/`.

See [SOURCES.md](SOURCES.md) for provenance and hashes, [CONTRIBUTING.md](CONTRIBUTING.md) before submitting changes, and [SECURITY.md](SECURITY.md) for security reporting and deployment notes.
