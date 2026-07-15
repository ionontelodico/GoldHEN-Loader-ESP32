# Changelog

All notable project changes will be documented in this file.

## [1.0.0] - 2026-07-15

- Added the ESP32-S3 N16R8 offline Wi-Fi host and captive portal.
- Vendored PSFree + Lapse at commit `08ecf038c94aa99b56e46c9f32e2e486f83656b6`.
- Added persistent browser upload and optional private build-time embedding for GoldHEN.
- Added a custom 16 MB partition layout and merged factory image.
- Switched the tested hardware profile from QIO to DIO flash after diagnosing a QIO boot loop.
- Added watchdog-based recovery from native USB Serial/JTAG download mode.
- Added reproducible PowerShell build and flash scripts, checksums, and GitHub Actions CI.
