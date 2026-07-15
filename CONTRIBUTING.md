# Contributing

Contributions that improve hardware compatibility, reliability, documentation, or the offline portal are welcome.

## Before opening a pull request

1. Do not add GoldHEN, games, keys, credentials, dumps, or other copyrighted/proprietary payloads.
2. Preserve upstream copyright and AGPL notices in `data/exploit/`.
3. Keep original ESP32-specific work compatible with the top-level MIT license.
4. Explain the exact ESP32-S3 module, flash/PSRAM configuration, and PS4 firmware used for hardware tests.
5. Avoid changing the tested `dio_opi` memory profile unless the change includes boot logs and a safe fallback.

## Build and validation

Run the same checks used by CI:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\setup.ps1
.\scripts\build.ps1
```

Also verify that:

- `data/goldhen.bin` does not exist;
- all `.mjs` files pass `node --check`;
- every PowerShell script parses without errors;
- `dist/SHA256SUMS.txt` matches the generated files;
- the serial log reports `mode:DIO`, 16 MB flash, and approximately 8 MB PSRAM on target hardware.

Keep pull requests focused and describe any user-visible or flash-layout changes clearly.
