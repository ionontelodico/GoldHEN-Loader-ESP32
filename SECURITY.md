# Security policy

## Supported versions

Security fixes are applied to the latest release and the default branch.

## Reporting a vulnerability

Use GitHub's private security-advisory feature when available. Please avoid publishing an unpatched issue that could expose nearby devices or corrupt flash contents. Include the firmware version, board model, reproduction steps, and relevant serial logs.

## Deployment considerations

- The default WPA2 password, `goldhen900`, is public and must not be treated as a secret.
- The local HTTP API has no authentication beyond access to the Wi-Fi network. A connected client can upload, replace, or delete the payload.
- Change the access-point credentials in `include/config.h` before building for shared or public environments.
- The server is intentionally offline and should not be bridged to an untrusted network.
- Uploaded payloads are persistent. Verify their source and hash before storing them on the device.
