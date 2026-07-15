# Component provenance

## PSFree + Lapse

- Upstream repository: https://github.com/Al-Azif/psfree-lapse
- Imported commit: `08ecf038c94aa99b56e46c9f32e2e486f83656b6`
- License: AGPL-3.0-or-later
- Served source snapshot: `data/exploit/`
- Local changes:
  - `data/exploit/index.html` provides the project-specific launch page.
  - `data/exploit/lapse.mjs` loads `/goldhen.bin` two seconds after a successful kernel exploit.

The complete served JavaScript and C source remains in the repository and in the LittleFS image alongside the AGPL license.

## PS4 9.00 kernel patch

- Served file: `data/exploit/kpatch/900.bin`
- Corresponding source: `data/exploit/kpatch/900.c`
- Public compiled-file mirror: https://github.com/ps4boot/ps4boot.github.io/blob/3d89a2dd0864330ab24a09c902c980ea19299ab6/900/kpatch/900.bin
- Git blob SHA-1: `9fa8389f776a4a6efdc2ba5dcc54ab939588bb36`
- SHA-256: `7dc0ca2ddfa7893e7ec787ea67db89c8d4d45a983facc6513fa7f93b811af3f1`
- Size: 754 bytes

This kernel-patch binary is separate from GoldHEN. The upstream Makefile and matching source are retained under `data/exploit/kpatch/`.

## Fonts

The Liberation Mono font and its license notices are retained in `data/exploit/fonts/`. See `FONTS.LICENSE` and `README.txt` in that directory.

## Build toolchain

- Python: 3.12 in GitHub Actions
- PlatformIO Core: `6.1.19`
- PlatformIO Espressif32 platform: `7.0.1`
- Arduino-ESP32: `2.0.17`
- esptool: `4.11.0`
- Target board profile: `esp32-s3-devkitc-1`
- N16R8 memory override: `dio_opi` with 16 MB flash and 8 MB Octal PSRAM

Direct Python build dependencies are pinned in `requirements-build.txt`. The GitHub Actions workflow rebuilds all public images without a payload and publishes their checksums as a workflow artifact.

## GoldHEN

GoldHEN is not included in the repository, Git history, CI artifacts, or default factory image. Users must obtain it from its author at https://ko-fi.com/SiSTRo/shop and upload or embed their own compatible copy.
