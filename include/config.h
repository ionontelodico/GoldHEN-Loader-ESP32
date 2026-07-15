#pragma once

// Change these values before building if you want a custom access point.
// The WPA2 password must be at least 8 characters long.
constexpr char kAccessPointSsid[] = "PS4-900-GoldHEN";
constexpr char kAccessPointPassword[] = "goldhen900";
constexpr unsigned char kAccessPointChannel = 6;

constexpr char kFirmwareVersion[] = "1.0.0";
constexpr char kPayloadPath[] = "/goldhen.bin";
constexpr char kPayloadTempPath[] = "/goldhen.bin.part";

constexpr unsigned long kMinimumPayloadBytes = 64UL * 1024UL;
constexpr unsigned long kMaximumPayloadBytes = 4UL * 1024UL * 1024UL;
