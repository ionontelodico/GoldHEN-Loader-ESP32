#include <Arduino.h>
#include <DNSServer.h>
#include <LittleFS.h>
#include <WebServer.h>
#include <WiFi.h>

#include "config.h"

namespace {

constexpr byte kDnsPort = 53;
const IPAddress kAccessPointIp(10, 1, 1, 1);
const IPAddress kNetmask(255, 255, 255, 0);

DNSServer dnsServer;
WebServer webServer(80);
File uploadFile;
bool uploadFailed = false;
String uploadError;
size_t uploadBytes = 0;

static_assert(sizeof(kAccessPointPassword) - 1 >= 8, "The Wi-Fi password must be at least 8 characters long");

String mimeTypeFor(const String &path) {
  if (path.endsWith(".html")) return "text/html; charset=utf-8";
  if (path.endsWith(".css")) return "text/css; charset=utf-8";
  if (path.endsWith(".js") || path.endsWith(".mjs")) return "text/javascript; charset=utf-8";
  if (path.endsWith(".json")) return "application/json; charset=utf-8";
  if (path.endsWith(".txt") || path.endsWith(".md")) return "text/plain; charset=utf-8";
  if (path.endsWith(".ttf")) return "font/ttf";
  if (path.endsWith(".svg")) return "image/svg+xml";
  if (path.endsWith(".png")) return "image/png";
  if (path.endsWith(".ico")) return "image/x-icon";
  if (path.endsWith(".bin")) return "application/octet-stream";
  return "application/octet-stream";
}

void addNoCacheHeaders() {
  webServer.sendHeader("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0");
  webServer.sendHeader("Pragma", "no-cache");
  webServer.sendHeader("Expires", "0");
  webServer.sendHeader("X-Content-Type-Options", "nosniff");
}

bool servePath(String path) {
  if (path.indexOf("..") >= 0 || path.indexOf('\\') >= 0 || path.indexOf('%') >= 0) {
    webServer.send(400, "text/plain; charset=utf-8", "Invalid path");
    return true;
  }

  if (path == "/exploit") {
    webServer.sendHeader("Location", "/exploit/", true);
    webServer.send(302, "text/plain", "");
    return true;
  }
  if (path.endsWith("/")) path += "index.html";
  if (!LittleFS.exists(path)) return false;

  File file = LittleFS.open(path, "r");
  if (!file || file.isDirectory()) {
    if (file) file.close();
    return false;
  }

  addNoCacheHeaders();
  webServer.streamFile(file, mimeTypeFor(path));
  file.close();
  return true;
}

void sendStatus() {
  const bool payloadPresent = LittleFS.exists(kPayloadPath);
  size_t payloadSize = 0;
  if (payloadPresent) {
    File payload = LittleFS.open(kPayloadPath, "r");
    if (payload) {
      payloadSize = payload.size();
      payload.close();
    }
  }

  String json;
  json.reserve(320);
  json += "{\"firmware\":\"";
  json += kFirmwareVersion;
  json += "\",\"ip\":\"";
  json += WiFi.softAPIP().toString();
  json += "\",\"flash_bytes\":";
  json += String(ESP.getFlashChipSize());
  json += ",\"psram_bytes\":";
  json += String(ESP.getPsramSize());
  json += ",\"psram_ok\":";
  json += psramFound() ? "true" : "false";
  json += ",\"payload_present\":";
  json += payloadPresent ? "true" : "false";
  json += ",\"payload_bytes\":";
  json += String(payloadSize);
  json += ",\"fs_total_bytes\":";
  json += String(LittleFS.totalBytes());
  json += ",\"fs_used_bytes\":";
  json += String(LittleFS.usedBytes());
  json += "}";

  addNoCacheHeaders();
  webServer.send(200, "application/json; charset=utf-8", json);
}

void failUpload(const String &message) {
  uploadFailed = true;
  uploadError = message;
  if (uploadFile) uploadFile.close();
  LittleFS.remove(kPayloadTempPath);
}

void handlePayloadUploadData() {
  HTTPUpload &upload = webServer.upload();

  if (upload.status == UPLOAD_FILE_START) {
    uploadFailed = false;
    uploadError = "";
    uploadBytes = 0;
    if (uploadFile) uploadFile.close();
    LittleFS.remove(kPayloadTempPath);
    uploadFile = LittleFS.open(kPayloadTempPath, "w");
    if (!uploadFile) failUpload("Unable to create the temporary file on LittleFS");
    return;
  }

  if (upload.status == UPLOAD_FILE_WRITE) {
    if (uploadFailed) return;
    if (uploadBytes + upload.currentSize > kMaximumPayloadBytes) {
      failUpload("The payload exceeds the 4 MiB limit");
      return;
    }
    const size_t written = uploadFile.write(upload.buf, upload.currentSize);
    if (written != upload.currentSize) {
      failUpload("Incomplete write to LittleFS");
      return;
    }
    uploadBytes += written;
    return;
  }

  if (upload.status == UPLOAD_FILE_END) {
    if (uploadFile) uploadFile.close();
    if (uploadFailed) return;
    if (uploadBytes < kMinimumPayloadBytes) {
      failUpload("File is too small to be a GoldHEN payload");
      return;
    }
    LittleFS.remove(kPayloadPath);
    if (!LittleFS.rename(kPayloadTempPath, kPayloadPath)) {
      failUpload("Unable to commit the uploaded payload");
    }
    return;
  }

  if (upload.status == UPLOAD_FILE_ABORTED) {
    failUpload("Upload aborted");
  }
}

void finishPayloadUpload() {
  addNoCacheHeaders();
  if (uploadFailed) {
    String json = "{\"ok\":false,\"error\":\"";
    json += uploadError;
    json += "\"}";
    webServer.send(400, "application/json; charset=utf-8", json);
    return;
  }
  String json = "{\"ok\":true,\"bytes\":";
  json += String(uploadBytes);
  json += "}";
  webServer.send(200, "application/json; charset=utf-8", json);
}

void deletePayload() {
  const bool removed = !LittleFS.exists(kPayloadPath) || LittleFS.remove(kPayloadPath);
  addNoCacheHeaders();
  webServer.send(removed ? 200 : 500, "application/json; charset=utf-8",
                 removed ? "{\"ok\":true}" : "{\"ok\":false}");
}

void redirectToPortal() {
  webServer.sendHeader("Location", String("http://") + kAccessPointIp.toString() + "/", true);
  webServer.send(302, "text/plain", "");
}

void handleNotFound() {
  const String path = webServer.uri();
  if (servePath(path)) return;

  // Requests for real resources return 404. Unknown hosts and extensionless
  // paths are redirected to the captive portal instead.
  if (path.startsWith("/exploit/") || path.indexOf('.') >= 0) {
    addNoCacheHeaders();
    webServer.send(404, "text/plain; charset=utf-8", "Resource not found");
  } else {
    redirectToPortal();
  }
}

bool mountFilesystem() {
  if (LittleFS.begin(false)) return true;
  Serial.println("LittleFS mount failed; formatting...");
  if (!LittleFS.format()) return false;
  return LittleFS.begin(false);
}

void configureHttpServer() {
  webServer.on("/", HTTP_GET, [] { servePath("/index.html"); });
  webServer.on("/api/status", HTTP_GET, sendStatus);
  webServer.on("/api/payload", HTTP_POST, finishPayloadUpload, handlePayloadUploadData);
  webServer.on("/api/payload", HTTP_DELETE, deletePayload);

  // Endpoints used by operating systems to detect captive portals.
  webServer.on("/generate_204", HTTP_GET, redirectToPortal);
  webServer.on("/gen_204", HTTP_GET, redirectToPortal);
  webServer.on("/hotspot-detect.html", HTTP_GET, redirectToPortal);
  webServer.on("/ncsi.txt", HTTP_GET, redirectToPortal);
  webServer.on("/connecttest.txt", HTTP_GET, redirectToPortal);
  webServer.onNotFound(handleNotFound);
  webServer.begin();
}

}  // namespace

void setup() {
  Serial.begin(115200);
  delay(250);
  Serial.println();
  Serial.println("Starting the PS4 9.00 ESP32 host...");

  if (!mountFilesystem()) {
    Serial.println("ERROR: LittleFS is unavailable");
    while (true) delay(1000);
  }

  WiFi.persistent(false);
  WiFi.mode(WIFI_AP);
  WiFi.setSleep(false);
  WiFi.softAPConfig(kAccessPointIp, kAccessPointIp, kNetmask);
  if (!WiFi.softAP(kAccessPointSsid, kAccessPointPassword, kAccessPointChannel, false, 4)) {
    Serial.println("ERROR: unable to start the access point");
    while (true) delay(1000);
  }

  dnsServer.start(kDnsPort, "*", kAccessPointIp);
  configureHttpServer();

  Serial.printf("SSID: %s\n", kAccessPointSsid);
  Serial.printf("Portal: http://%s/\n", WiFi.softAPIP().toString().c_str());
  Serial.printf("Flash: %u bytes | PSRAM: %u bytes | LittleFS: %u/%u bytes\n",
                ESP.getFlashChipSize(), ESP.getPsramSize(), LittleFS.usedBytes(),
                LittleFS.totalBytes());
}

void loop() {
  dnsServer.processNextRequest();
  webServer.handleClient();
  delay(2);
}
