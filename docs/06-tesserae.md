# 06 · Running Tesserae on the EPD-42S (Android)

**Goal:** the panel shows Tesserae dashboards in real 16-level grey, refreshed on Tesserae's schedule, recovering by itself after power cuts and network drops.

```
Tesserae server (HA App or standalone, :8765)
   │  Playwright render → trmnl_png_gray16 → /renders/<digest>.png
   │
   │  REST v1:  POST /api/v1/device/discover   (MAC, kind, panel_w/h, gamut)
   │            GET  /api/v1/device/<id>/frame  (ETag → 200 / 304 / 204)
   │            POST /api/v1/device/<id>/status (→ next_poll_s, config)
   ▼
Android 5.1 client app on the panel (boot receiver, HOME activity)
   BitmapFactory.decode → ImageView.setImageBitmap → View.postInvalidate(101)  ← Avalue GC16 full refresh
```

## 1. The existing client: BuilderBench/Tesserae-EPD-42S (layuso)

- Repo: https://github.com/BuilderBench/Tesserae-EPD-42S (moved from `layuso/Tesserae-EPD-42S`). Reviewed at `f469468`, 2026-10-31.
- Java, minSdk 22, targetSdk 28, AGP 7.3.1. CI runs on a self-hosted ARM64 runner.
- The README says **"Not yet verified on hardware"**. It also says not to uninstall a working TRMNL client until this one is proven.

What it already does well:
- Native REST pairing:
  - `discover`, then the user approves in Tesserae, then the client gets a token.
  - Manual pairing with `X-Pairing-Code` is also supported.
  - `device_id = avalue_<eth0 MAC>`.
- Steady state:
  - `GET /frame` with `If-None-Match`, handling 200/304/204.
  - `POST /status` heartbeat, honouring `next_poll_s` and `config.always_on`.
- Optional MQTT wake on `tcp://<host>:1883`, using Paho 1.2.5.
- Boot and cache:
  - A `BOOT_COMPLETED` receiver.
  - It caches the last frame and repaints it at boot.
- Security: same-origin and path checks on the frame URL.

### Gaps, in order of importance

| # | Problem | Where | Effect |
|---|---|---|---|
| 1 | **HTTPS only.** `safeBase()` throws on anything not starting `https://`. `downloadPng()` rebuilds the frame URL as `https://` on the origin's host and port. | `NativeTesseraeClient.java` | A default Tesserae on `http://<host>:8765` **can't be used at all**. Using HTTPS with a Let's Encrypt cert fails on Android 5.1 unless you install ISRG Root X1 ([05](05-software-options.md#tls-and-lets-encrypt-on-android-51)). |
| 2 | **Wrong renderer for the panel.** It pairs as `kind: circuitpython_generic` with `gamut: gray_16`. That kind renders with `circuitpython_png`, whose palette selection (`app/quantizer.py: palette_for_circuitpython_gamut`) has **no `gray_16` case**, so it falls through to the **6-colour Spectra palette**. | Tesserae side | Frames get dithered to black/white/red/yellow/blue/green, then Android turns them to grey. The result is a muddy dither, not a clean 16-grey ramp. |
| 3 | **No GC16 refresh.** It calls `setImageBitmap()` but never the Avalue `postInvalidate(101)`. | `MainActivity.java` | Greys may render as fast-mode B&W, and ghosting builds up (see [04](04-display-epdc.md)). |
| 4 | **Hard size check.** It throws unless the bitmap is exactly 2880×2160, and it ignores `native_w`/`native_h`/`rotation` from `/frame`. | `MainActivity.java` | Fine while the device is landscape. It breaks if a portrait canvas ever yields a 2160×2880 frame. |
| 5 | **Memory.** It decodes a 2880×2160 frame at default ARGB_8888, which is ~25 MB a bitmap, plus the cached one. | `MainActivity.java` | Risk of OOM on Dalvik's default heap. RGB_565 halves it and matches the 16 bpp framebuffer. |
| 6 | MQTT is optional extra machinery. | `MqttFrameNotifier.java` | REST plus `next_poll_s` is enough for a mains-powered panel, as recommended on Discord on 2026-10-30. |

## 2. Server side: a dedicated kind

[`tesserae/hardware/avalue/epd_42s.json`](../tesserae/hardware/avalue/epd_42s.json) in this repo is a ready-to-drop catalog entry:
- id `avalue_epd_42s`
- protocol `circuitpython_generic`, which reuses the REST discover/frame/status flow
- `renderers: ["trmnl_png_gray16"]`: an 8-bit `L` PNG dithered to a 16-level grey ramp
- panel 2880×2160 landscape, `gamut: gray_16`, native 2880×2160

It was **validated against Tesserae `800a0d86`**. `app.hardware_catalog.discover_hardware()` accepts it with no errors, and `device_loader.discover()` registers kind `avalue_epd_42s` with renderer `trmnl_png_gray16`.

To use it:
- Copy it to `tesserae/hardware/avalue/epd_42s.json` and restart, or open it as a PR.
- The client then has to pair with **`"kind": "avalue_epd_42s"`** (patch 2 below).
- It keeps the "UNVERIFIED ON HARDWARE" note until someone confirms it on a real unit.

**Optional upstream fix:** teach `palette_for_circuitpython_gamut()` about `gray_8`/`gray_16` (a grey ramp, not Spectra).
Then any generic CircuitPython-style client that declares `gray_16` gets a sensible frame. This is independent of the catalog entry.

## 3. Client patches (against BuilderBench/Tesserae-EPD-42S)

Each patch is small. Either fork the repo, or send these upstream to layuso.

**Patch 1: allow plain HTTP on the LAN, and keep the origin's scheme.**
```java
// NativeTesseraeClient.safeBase()
if (!(b.startsWith("https://") || b.startsWith("http://")))
    throw new IllegalArgumentException("Server URL must start with http:// or https://");

// NativeTesseraeClient.downloadPng(): fetch with the origin's scheme instead of forcing https
URL fetch = new URL(origin.getProtocol(), origin.getHost(), origin.getPort(), image.getFile());
HttpURLConnection c = open(fetch, "GET");
```
`android:usesCleartextTraffic` is ignored below API 23, so Android 5.1 needs no manifest change. Set it to `true` anyway for clarity.
If you want to keep HTTPS-only for internet-facing servers, allow `http://` only for RFC 1918 hosts.

**Patch 2: pair as the dedicated kind, and declare the framebuffer.**
```java
// MainActivity.identity()
j.put("kind", "avalue_epd_42s");
j.put("panel_w", 2880); j.put("panel_h", 2160);
j.put("rotation", 0);              // panel_w/h are the framebuffer; Tesserae turns the canvas server-side
j.put("gamut", "gray_16");
j.put("format", "png");
```

**Patch 3: GC16 full refresh after every new frame.**
Add the `Epd` helper class from [04](04-display-epdc.md#avalues-refresh-mode-api-the-important-bit), then:
```java
frame.setImageBitmap(bmp);
Epd.postInvalidate(frame, Epd.GC16_FULL);   // 101; falls back to plain invalidate off-Avalue
```

**Patch 4: size check against what the server says.**
```java
int nw = reply.data.optInt("native_w", reply.data.optInt("panel_w", 2880));
int nh = reply.data.optInt("native_h", reply.data.optInt("panel_h", 2160));
if (bmp.getWidth() != nw || bmp.getHeight() != nh) {
    if (bmp.getWidth() == nh && bmp.getHeight() == nw) bmp = rotate90(bmp);   // tolerate a turned frame
    else throw new Exception("Unexpected frame " + bmp.getWidth() + "x" + bmp.getHeight());
}
```

**Patch 5: decode lean.**
```java
BitmapFactory.Options o = new BitmapFactory.Options();
o.inPreferredConfig = Bitmap.Config.RGB_565;   // 12.4 MB instead of 24.9 MB; matches the 16 bpp fb
Bitmap bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.length, o);
```
Also add `android:largeHeap="true"`, and recycle the previous bitmap after the swap.

**Patch 6 (robustness):** keep the app alive and the network honest.
- Make the activity a HOME launcher (see [02 §7](02-first-boot-and-adb.md#7-set-your-app-as-the-home-screen-kiosk)) and keep the screen on.
- Run the poll loop off a `Handler`/`AlarmManager`, not a bare thread.
- Treat N consecutive failed polls as a network failure, and let a root watchdog reboot ([03](03-networking-wifi.md#ethernet-reliability-on-the-stock-build)).

## 4. Step by step

1. **Prepare the panel**
   - Power, ADB, and disable AdSign ([02](02-first-boot-and-adb.md)).
   - Run `scripts/collect-device-info.sh` and keep the dump.
2. **Network**
   - Fit an RTL8822BE card and join Wi-Fi, or use a bridge ([03](03-networking-wifi.md)).
   - Give the panel a DHCP reservation.
3. **Tesserae server**
   - Reachable on the LAN, e.g. `http://192.168.1.10:8765`.
   - Add `hardware/avalue/epd_42s.json` and restart.
   - Create a 2880×2160 landscape dashboard, or portrait if you'll hang the panel that way. Tesserae rotates server-side.
4. **Build the client**
   ```sh
   git clone https://github.com/BuilderBench/Tesserae-EPD-42S && cd Tesserae-EPD-42S
   # apply patches 1–5
   ./gradlew assembleDebug
   adb install -r app/build/outputs/apk/debug/app-debug.apk
   ```
5. **Pair**
   - Open the app and enter the server URL; it calls `discover`.
   - In Tesserae → Devices, approve the pending `avalue_<mac>` device. Kind should read **Avalue EPD-42S / EPD-42T**.
   - The app receives its token and starts polling.
6. **Lock it down**
   - Set the app as Home.
   - Make sure the `BOOT_COMPLETED` receiver fires.
   - Install a reachability watchdog that reboots after ~5 minutes without the server.
7. **Verify**
   - Smooth 16-grey gradients, with no colour-dither speckle.
   - A full black/white flash on each new frame, from GC16.
   - No accumulated ghosting after a day.
   - `adb logcat -s TesseraeEPD` shows `Heartbeat OK; next poll …` and `Frame displayed 2880x2160`.

## 5. Writing a client from scratch instead

If you write your own native app, here's the minimum feature set, based on everything above:
- **Platform:** minSdk 22, `HttpURLConnection`, no Play Services, plain Java or Kotlin without coroutines-heavy libraries.
- **Network:**
  - Server URL entered by hand. Optional mDNS via `NsdManager`, which is unreliable across bridges.
  - HTTP allowed on the LAN.
  - REST only: discover → approve → `/frame` (ETag) → `/status` (`next_poll_s`).
- **Rendering:**
  - Decode as RGB_565, then `setImageBitmap`, then `postInvalidate(101)` by reflection.
  - Optionally use region modes (34/1) for small partial updates, with a periodic 101.
- **Lifecycle:**
  - HOME and `BOOT_COMPLETED`; repaint the cached frame at boot.
  - No UI chrome; a hidden settings screen on a key chord or long-press of a USB keyboard key.
- **Ops:**
  - Expose last-error and last-frame state in `/status`, so Tesserae can show device health.
  - Ship a root watchdog script, installed via ADB, that reboots on lost reachability.
