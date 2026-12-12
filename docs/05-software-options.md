# 05 · Software options (other than Tesserae)

The guiding rule from everyone who has made this panel look good is to **render on a server and send the panel a finished greyscale bitmap**.
Android 5.1 and WebView 39 are too old for modern web dashboards.

| Option | How it works | Status on EPD-42S | Notes |
|---|---|---|---|
| **Tesserae** | Server renders dashboards (Playwright) → device pulls PNG via REST | Client exists, **unverified on hardware** | See [06](06-tesserae.md) |
| **OpenDisplay WiFi + HA** ([app](https://github.com/balloob/opendisplay-android), [add-on](https://github.com/balloob/home-assistant-addons/tree/main/opendisplay-wifi)) | HA add-on serves images on TCP 2446; app discovers via mDNS `_opendisplay._tcp` | ✅ Works | Wire format is **1 bpp**, so no greys without andymassey's patch (PNG passthrough + `postInvalidate(101)`). mDNS-only discovery. |
| **Puppet** ([add-on](https://github.com/balloob/home-assistant-addons/tree/main/puppet)) | Headless-browser screenshots of HA dashboards, fed to OpenDisplay | ✅ Works | Fetch, save and serve; updates every few minutes, not live |
| **HR018 e-newspaper** ([repo](https://github.com/andygmassey/HR018-e-newspaper), MIT) | Mac mini fetches newspaper PDFs → 200 DPI raster → patched OpenDisplay | ✅ Running for months | Best reference for greyscale, watchdog and deployment scripts |
| **Fully Kiosk Browser 1.59.2** ([apk](https://www.fully-kiosk.com/files/2025/10/Fully-Kiosk-Browser-v1.59.2.apk)) | Kiosk browser pointed at a local web page | ✅ Works; the free tier is enough (solrb) | Still WebView 39 inside |
| **WebView Kiosk** ([repo](https://github.com/nktnet1/webview-kiosk)) | Open-source kiosk; MQTT not paywalled | ✅ Works (mmakes) | Same WebView 39 limits |
| **Custom WebView app** | tuxguy's PHP/JS pages in a minimal WebView wrapper, using the Avalue refresh modes | ✅ Works, days unattended | Uses the refresh modes; ignores TLS errors |
| **Static slideshow page** | Layla June's `eink.html` with localStorage rotation, from Apache/Express on a LAN box | ✅ Works | Simple; content pre-oriented per folder |
| **Dakboard** | Official app needs Android 8 | ❌ Not directly | Render it with headless Chromium server-side and push the image instead |
| TRMNL BYOS clients | layuso built a TRMNL-style client for this panel earlier | Reported working (layuso) | Not reviewed here |

## TLS and Let's Encrypt on Android 5.1

Expect certificate errors on any HTTPS site that uses **Let's Encrypt** (mmakes, tuxguy).
- **Cause:** Android 5.1's CA store predates **ISRG Root X1**, and the old DST Root CA X3 cross-sign expired in 2021.
- **Workarounds:**
  1. **Use plain HTTP on your LAN.** This is the simplest; most people serve from a local box.
  2. Install ISRG Root X1 **into the system store**. You have root, so:
     ```sh
     # on your computer
     curl -O https://letsencrypt.org/certs/isrgrootx1.pem
     H=$(openssl x509 -inform PEM -subject_hash_old -in isrgrootx1.pem -noout)   # Android <7 uses the *old* hash
     cp isrgrootx1.pem "$H.0"
     adb remount   # or: adb shell mount -o rw,remount /system
     adb push "$H.0" /system/etc/security/cacerts/
     adb shell chmod 644 /system/etc/security/cacerts/$H.0
     adb reboot
     ```
     [Unverified on this unit, but this is the standard method for rooted Android 5.x.] It fixes `HttpURLConnection` and WebView.
     Expect old OpenSSL and TLS 1.2-only limits. ECDSA chains and TLS 1.3-only servers may still fail.
  3. Ignore certificate errors in your own app. Not recommended outside a trusted LAN.

## Android version constraints for app developers

- `minSdkVersion` ≤ **22**. Target SDK 28 or lower avoids newer runtime behaviours. layuso uses `compileSdk 33` / `targetSdk 28`, and that works.
- Java 8 language features are fine with desugaring. Avoid APIs above 22 or guard them.
- **TLS:** Android 5.x enables TLS 1.2 by default but has no TLS 1.3. OkHttp 3.12.x is the last line that supports API 21–22; plain `HttpURLConnection` is fine.
- **No Google Play Services.**
- There is **no touch** on the community units. Build for keyboard/mouse or no input. The physical buttons are Power, Vol± and Home.
