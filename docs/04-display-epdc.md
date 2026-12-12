# 04 · The display: EPDC, refresh modes, greyscale, rotation

## Pipeline

```
App View ──► SurfaceFlinger (16 bpp RGB565, ~50 fps) ──► /dev/graphics/fb0  (mxc_epdc_fb)
                                                           │
                               i.MX7D EPDC + PxP ◄─────────┘  waveform: /lib/firmware/imx/epdc/epdc_ED060XH2C1.fw
                                       │                     (copied at boot from the p10 waveform partition)
                                       ▼
                         ED420TT3 / ED420TE1 42" panel, 2880×2160, 16 grey levels
```

- The kernel is NXP's `mxc_epdc_fb` driver. Kernel cmdline: `video=mxcepdcfb:ED060XH2C1,bpp=16`.
  The "ED060XH2C1" name is a leftover. Avalue's flasher copies the real 42" waveform to that filename (see [08](08-firmware-analysis.md)).
- Android geometry:
  - 2880×2160 **landscape**
  - framebuffer rotation **2** (180°)
  - `ro.sf.lcd_density=240`, `ro.sf.hwrotation=0`
  - `ro.product.display=eink`
- Physical pitch is ~0.2975 mm, which is **~85 ppi**. The 240 dpi setting is a UI scale, not a physical density.

## Avalue's refresh-mode API (the important bit)

Avalue patched the Android framework so an app can choose the EPDC update mode per invalidate. andymassey found this by decompiling the preinstalled demo apps
(`com.example.fastpageturn`, `.Highlight`, `.concurrent`, `.myanimation`, `.handwriting`):

| Mode | Behaviour | Seen in |
|---:|---|---|
| 1 | Regional partial update of a `Rect` | Highlight |
| 4 | Fastest black-and-white update (DU-like); ~6 fps animation at 160 ms/frame | Animation |
| 34 | Regional partial update, tile-sized (`postInvalidateDelayed(delay,l,t,r,b,34)`) | Concurrent |
| 97 | Full-screen clear (GC16) | Highlight |
| 98 | Fast page turn with some grey | FastPageTurn |
| 100 | Rapid sequential, B&W only, most ghosting | FastPageTurn |
| **101** | **Full GC16 refresh: 16 greys, clears ghosting** | Animation (every 72 frames) |

**Use 101 after painting a new full-screen image.** Without it the EPDC can fall back to a fast mode, and greys come out as B&W or poorly rendered.
This is what gave andymassey real 16-level newsprint, and what fixed tuxguy's ghosting.

The added methods (patched `android.view.View`):
```java
void invalidate(int mode)
void postInvalidate(int mode)
void postInvalidateDelayed(long delayMs, int left, int top, int right, int bottom, int mode)
```

These overloads are **not in AOSP**. Compiled against the stock SDK they won't resolve, so call them **by reflection** and fall back cleanly on other devices:

```java
import android.view.View;
import java.lang.reflect.Method;

final class Epd {
    static final int GC16_FULL = 101;   // full 16-grey refresh, clears ghosting
    static final int FAST_BW   = 4;     // fastest, B&W only
    static final int REGION    = 34;    // tile-sized partial
    private static Method sPostInvalidateMode;
    private static boolean sProbed;

    static boolean available() {
        if (!sProbed) {
            sProbed = true;
            try { sPostInvalidateMode = View.class.getMethod("postInvalidate", int.class); }
            catch (NoSuchMethodException ignored) { sPostInvalidateMode = null; }
        }
        return sPostInvalidateMode != null;
    }

    /** Ask the Avalue EPDC for a specific update mode; plain invalidate elsewhere. */
    static void postInvalidate(View v, int mode) {
        if (available()) {
            try { sPostInvalidateMode.invoke(v, mode); return; } catch (Exception ignored) { }
        }
        v.postInvalidate();
    }
}

// usage, after decoding a new frame:
imageView.setImageBitmap(bitmap);
Epd.postInvalidate(imageView, Epd.GC16_FULL);
```

Notes:
- `View.postInvalidate(int)` with a **single** `int` doesn't exist in AOSP, so finding it is a reliable test for the Avalue framework.
- The demo apps' sources are **not** in this repo. andymassey shared the decompiled Java privately; ask on Discord.
- The BuilderBench/Tesserae client sets `android:hardwareAccelerated="false"`. Whether the mode API needs software rendering is **untested**.
  Test with and without, and keep it off if in doubt.

### Lower-level alternative (root, native)

The kernel exposes NXP's standard `MXCFB_SEND_UPDATE` ioctl on `/dev/graphics/fb0`, which takes a waveform mode, update mode, region and temperature.
A root native helper could drive updates directly and bypass SurfaceFlinger.
Avalue's framework mode numbers above are **not** the kernel waveform IDs, and the mapping is unknown. [Unverified; not tried by anyone yet]

## Greyscale

- The panel does **16 grey levels** under GC16.
- The framebuffer is **16 bpp RGB565**. An 8-bit grey from a decoded PNG survives as a 16-level ramp.
  The multiples of 17 (0x00, 0x11 … 0xFF) stay distinct in RGB565.
- **Best results come from dithering to 16 greys server-side**. The panel then gets exact levels and the waveform has no guessing to do.
  This is what Tesserae's `trmnl_png_gray16` renderer does: an 8-bit `L` PNG holding ≤16 distinct values.
- **Don't send 1-bit frames.** OpenDisplay's wire format is 1 bpp, so before andymassey's patch the panel showed "pure black-and-white dither".
- People report that boosting saturation and contrast before converting to grey helps photos and art (Layla June, nifre). Escher prints are a community favourite.

## Ghosting and refresh hygiene

- Fast modes (4/98/100) accumulate ghosting. Do a **mode-101 full refresh** periodically:
  - Avalue's Animation demo does one every 72 frames.
  - For a dashboard that repaints every few minutes, use 101 on **every** full-frame change, which is simplest.
  - Or use partial modes for small widgets plus a 101 every N updates.
- CSS tricks that flash the page white before drawing are worse than the native modes (tuxguy).
- balloob's unit got stuck on a white screen while running an app that flashed white between pictures. That was a crash loop plus storage corruption, not panel damage (see [07](07-recovery-and-flashing.md)).

## Rotation

- **Don't force portrait at OS level.** `ro.sf.hwrotation=270` skews or fractures custom apps and WebView; only the stock Browser is unaffected.
  SurfaceFlinger can crash. See [02 §6](02-first-boot-and-adb.md#6-keep-the-screen-in-landscape).
- Rotate **content** instead: server-side (Tesserae does this per device) or in CSS.
- Avalue does ship a **270° Linux image** (`MFG-Tools_20211126(Linux_2G_270_eMMC)_TTx`), so portrait is supported in their Linux build. The Android images available are all 180°.

## Web content (WebView 39)

- The system WebView is **v39** (Chromium 39, 2014): no CSS Grid, old flexbox, ES5-era JS.
- Replacing it with v95 failed: the framework only looks for `com.android.webview`, and modern builds use `com.google.android.webview`. There is probably a signature check too (mmakes, tuxguy).
- **Render server-side and ship a bitmap.** Tesserae, OpenDisplay+Puppet and the HR018 newspaper all do this.
  If you must use a browser, keep the HTML ES5/flexbox-simple, or use Fully Kiosk / WebView Kiosk (see [05](05-software-options.md)).

## The "e-ink driver board" question

Several people asked whether the panel can be driven without the Android computer.
- The panel is fed directly by the i.MX7D's EPDC over two 50-pin FPCs (CN6/CN7) at +27 V gate voltage (J7 = 2-3).
- There's no separate TCON board to repurpose in this design. E Ink's **Salt** USB TCON for this panel family (VB3300-RBA) is a separate product.
- The realistic non-Android route is Linux on the same board. Avalue's own Linux image uses NXP's 4.1.15 BSP with the vendor EPDC driver (see [08](08-firmware-analysis.md)).
  Support for this EPDC in mainline Linux is unclear. [Unverified]
