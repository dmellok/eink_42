# 01 · Hardware

> **Confidence tags used in this repo**
> - **[Official]**: Avalue or E Ink documentation (download links in [`reference/`](../reference/README.md))
> - **[Measured]**: read off a community unit over ADB, UART or a multimeter
> - **[Reported]**: one or more community members say so; not independently verified
> - **[Unverified]**: inference or guess; treat with care

## Which device is this?

Avalue sold the same 42" monochrome E Ink signage platform under a few names:

| Name / SKU | Notes |
|---|---|
| **EPD-42T** (`EPD-42T-SIT-A1R`, `EPD-42T-3`) | The catalogue product: bezel enclosure, projected-capacitive touch (ILI2325, USB), Android or Linux. [Official] |
| **EPD-42T-B1** | "True-Flat" (bezel-less) variant. It has its own OS images on Avalue's wiki. [Official] |
| **EPD-42S-SIDA0-01R** | Model on the sticker of the second-hand units sold via r/eink by u/MINTimpala in March 2026 (~50 units, ex-digital-signage running 22Miles AdSign). **No touch hardware at all**. Per Avalue support (relayed by layuso), they are customised non-touch panels running the standard image. [Measured / Reported] |
| **EMX-IMX7** (`EMX-IMX7-A1R` 1 GB / `-A2R` 2 GB) | The mainboard inside all of the above. [Official] |
| EPD-4200 / EPD-31xx (T1000) | A **different** product line that uses E Ink's "Salt"/T1000 external TCON. Not what we have. [Official] |

> ⚠️ The community getting-started guide on Discord says the panel uses E Ink's VB3300-RBA Salt driving board.
> That mixes up two things:
> - **VB3300-RBA is the panel module's part number.** Avalue's own waveform files are named
>   `…_ED420TT3S1_VB3300-RBA_TC.fw` (see [firmware analysis](08-firmware-analysis.md)).
> - **Salt (T1000) is E Ink's separate USB eval TCON** for that panel. It is **not** in these units.
>
> Here the panel is driven directly by the i.MX7's built-in EPDC. The framebuffer is `mxc_epdc_fb`, and
> the EMX-IMX7 board has two 50-pin parallel EPD FPC connectors. [Official + Measured]
>
> Panel/waveform variants seen in Avalue's images:
> - **ED420TT3 / VB3300-RBA**: True-Flat image (waveform revisions R322 TA0A02 and R340 TA0D01).
> - **ED420TE1T2**: bezel/touch image (waveform V220 C299 EA0701).
>
> Check which one your unit has before reflashing (`cat /lib/firmware/imx/epdc/waveform/wfver.txt`).

## Specifications

| | Value | Source |
|---|---|---|
| SoC | NXP i.MX 7Dual (`MCIMX7D7DVM10SD`): 2× Cortex-A7 @ up to 1 GHz + Cortex-M4 | [Official] |
| RAM | 2 GB DDR3L (1 GB variant exists) | [Official] / [Measured: 2 GB] |
| Storage | 8 GB eMMC + microSD slot | [Official] |
| Panel | E Ink **ED420TE1**, 42", monochrome, active-matrix TFT electrophoretic | [Official] |
| Resolution | 2160 × 2880 (H × V, portrait-native per Avalue). **Android framebuffer is 2880 × 2160 landscape**, with framebuffer rotation = 2 (180°) | [Official] / [Measured] |
| Grey levels | 2 to 16 (1 to 4 bit) | [Official, E Ink shop] |
| Pixel pitch | 0.2975 mm → **~85 ppi physical**. Android reports 240 dpi logical. | [Official] / [Measured] |
| Active area | ≈ 857 × 643 mm (derived from pitch) | [Derived] |
| Contrast | 15:1 typ. Viewing angle 180° all directions. | [Official] |
| Touch | EPD-42T: PCAP, ILI2325 over USB. **EPD-42S units: none** | [Official] / [Measured] |
| Ethernet | 1× RJ45 Gigabit, ICPlus IP1001M PHY | [Official] |
| Wireless | **None fitted.** 1× M.2 E-Key socket (`M2KE1`) "for WiFi/BT module expansion". The chassis has two capped antenna openings. | [Official] |
| USB | 2× USB-A 2.0 (edge), 1× micro-USB OTG (ADB / MTP / flashing), 4× internal USB 2.0 on headers JUSB1/JUSB2 | [Official] |
| Audio | WM8960 codec, 2× 0.5 W speaker wafers (CN1/CN2). No speakers fitted on our units. | [Official] / [Reported] |
| Power | 12 V DC, adapter rated 60 W (12 V / 5 A), lockable DC jack | [Official] |
| Size / weight | 918.8 × 704.6 × 37.6 mm, 6.5 kg | [Official] |
| Mounting | VESA 100×100 | [Official] |
| Operating temp | 0 to 40 °C (wide-temp −15 to 65 °C optional) | [Official] |
| Front / rear rating | IP65 front, IPX1 rear | [Official] |
| Certs | CE (EN 62368-1), FCC Part 15 Class B | [Official] |

## External ports, buttons and LED

Left to right on the panel's I/O box [Reported]:

1. **DC barrel jack**: threaded/locking. 5.5 mm OD, centre positive. Early reports said 2.1 mm ID; the bundled locking plug looks like 2.5 mm. Measure yours.
2. **micro-USB**: OTG port. Used for ADB, Android File Transfer (MTP), and NXP MfgTool flashing.
3. **2× USB-A**: keyboard and mouse work (USB HID). Can also power a small travel router such as the GL.iNet Mango [Reported].
4. **RJ45** Ethernet.

Buttons: **Power**, **Vol+**, **Vol−**, and a **Home** circle on the bezel.
LED: **green** when on. **Red** when Power and both volume keys are held during power-on [Reported].

## Power

- Official: 12 V / 5 A (60 W), 5.5 × 2.5 mm (or 2.1 mm) locking barrel, **centre positive**.
- Community-confirmed alternatives: **12 V 2 A, 2.5 A and 3 A** supplies all work for normal operation.
  Specific reports:
  - FSP 60 W 12 V 5 A with locking barrel: <https://a.co/d/0cSLnMST>
  - ALITOVE 12 V 2.5 A: <https://www.amazon.com/dp/B0D476TCVW>
  - CENTROPOWER 12 V 5 A: <https://www.amazon.com/dp/B0BZHH3HVR>
  - Assorted spare 12 V 2 A supplies (issackelly)
- Some units shipped with a **D-Link DPE-301GS PoE splitter** set to 12 V 2.5 A.
- A 5 A supply gives headroom. Large full-screen GC16 refreshes are the peak load. No one has measured the actual draw yet (see [open questions](09-open-questions.md)).

## Inside: EMX-IMX7 mainboard

The board sits in the box behind the I/O panel. You reach it by removing the rear cover with a Phillips #1 driver.
Full connector list and pinouts are in the [EMX-IMX7 user manual](https://shopkits.eink.com/en/download/02230202178d474233/User%20Manual%20-%20EMX-IMX7%20Reflective%20Electrophoretic%20Display%20System%20Board.pdf) (E Ink shop download).

### Jumpers

| Jumper | Function | Settings |
|---|---|---|
| **J7** | EPD gate power select (3×1, 2.0 mm) | 1-2 = +22 V (31.2" panels) · **2-3 = +27 V (42"; leave alone!)** |
| **J39** | Boot config (3×2, 2.0 mm) | **eMMC boot (default)** / SD boot |
| **J40** | Boot mode (3×2, 2.0 mm). The manual calls it "Boot Tamper"; the programming guide uses it for flashing. | **Boot: 3-5, 2-4** · **Programming (USB serial-download): 1-3, 4-6** |

### Debug UART: `JUART1` (Cortex-A7 console)

4×1 wafer, 2.0 mm pitch. **JST-PH 2.0 4-pin** plugs fit (Guillaume; e.g. <https://www.amazon.com/dp/B0DWXXPF7H>).

| Pin | Signal |
|---|---|
| 1 | **+5 V: do not connect to your adapter's VCC** |
| 2 | UART1_TXD (3.3 V out) → adapter RX |
| 3 | UART1_RXD (in) ← adapter TX |
| 4 | GND |

- Use a **3.3 V** USB-TTL adapter.
- Baud is **115200 8N1**. Avalue's kernel cmdline sets `console=ttymxc0,115200`, and UART1 = `ttymxc0`. [Official image]
- This gives U-Boot and a kernel console.
- Some community members called this the JTAG port. It is actually the debug UART. There is no documented JTAG header.
- `JUART2` is the Cortex-M4 debug UART, with the same pinout.

### Other internal connectors (abridged)

| Label | What | Notes |
|---|---|---|
| `M2KE1` | M.2 E-Key socket | WiFi/BT. PCIe-attached cards work (RTL8822BE). See [WiFi](03-networking-wifi.md). |
| `CN6`, `CN7` | 2× 50-pin 0.5 mm EPD FPC connectors | Parallel EPDC bus to the panel (gate/source drivers, VCOM, ±15 V, +22/27 V, −20 V) |
| `CN4` | 12-pin GPIO wafer (1.25 mm) | PCA9555 GPIO10-15, `MX7_RST_B`, `EXT_BUTTON_IN#`, green/orange LED, +5 V |
| `JI2C1`–`JI2C4`, `CN5` | I²C wafers | `CN5` also carries +12 V |
| `JUSB1`, `JUSB2` | 2× internal dual USB 2.0 headers (2×5, 2.0 mm) | Handy for an internal USB device |
| `BT1` | RTC battery (CR2032) | |
| `CN1`, `CN2` | Speaker L/R (0.5 W) | |

## Software as shipped [Measured: andymassey's ADB dump, 2026-04-10]

| | |
|---|---|
| Android | **5.1.1**, build `sabresd_7d_eink-eng 5.1.1 2.1.0-ga-rc3` (July 2018). This is NXP's `L5.1.1_2.1.0` BSP. |
| Build type | **`eng`**: `adb shell` is **root (uid 0)** and `/system` can be remounted rw (no dm-verity) |
| Kernel | Linux **3.14.52**, built by Avalue, March 2021. Avalue's True-Flat image ships `3.14.52-141251-gad39c2546e4a-dirty #109 … Wed Mar 24 16:20:21 CST 2021`, which is very likely the same build. Compare with `adb shell cat /proc/version`. |
| Kernel cmdline | `console=ttymxc0,115200 … video=mxcepdcfb:ED060XH2C1,bpp=16 androidboot.selinux=disabled androidboot.dm_verity=disabled` (from Avalue's image) |
| Product | `sabresd_7d_eink` / `SABRESD_MX7D` |
| ABI | `armeabi-v7a` (32-bit) |
| Display driver | `mxc_epdc_fb` (NXP EPDC), 16 bpp framebuffer, 240 dpi, SurfaceFlinger at 50 fps |
| Waveform | `/lib/firmware/imx/epdc/waveform/epdc_ED060XH2C1.fw`. Despite the 6" panel name, this is the real 42" waveform: Avalue's flasher copies e.g. `320_R322_TA0A02_ED420TT3S1_VB3300-RBA_TC.fw` to that filename because the NXP driver expects it (`video=mxcepdcfb:ED060XH2C1`). It lives on its own partition (`mmcblk2p10`, 2 GB "AVALUEDATA"), which also holds `wfver.txt`. |
| Storage | `/system` 346 MB (≈53 MB free), `/data` 3.6 GB, `/cache` 488 MB, `/device` 6.7 MB |
| WiFi drivers | **Built into the kernel:** `rtl88x2be` v5.2.21.1 (RTL8822BE, PCIe) and `bcmdhd`, per Avalue's images ([08](08-firmware-analysis.md)). `/system/lib/modules/` also has `8821as.ko` (Realtek 8821AS, **SDIO**), `bcmdhd.ko`, `cfg80211_realtek.ko` and an `ath6k/` dir. These were built for a different kernel (vermagic `…-141239-g56fac54`). **No `ath10k`** anywhere. |
| WebView | v39 (`com.android.webview`). It can't be upgraded because the framework is hard-wired to that package name. |
| Sensors | Accelerometer and gyro drivers advertised but fail chip-ID probe, so they're unusable (layuso) |
| Input | `snvs-pwrkey`, GPIO volume keys, USB HID. No touch. |
| Preinstalled | `com.miles22.adsign` (22Miles AdSign v5.4.40226, in /data), Avalue demo apps in `/system/app/` (FastPageTurn, Animation/`myanimation`, Concurrent, Highlight, handwriting, handwriting2), `com.fsl.ethernet`, `com.fsl.android.ota`, `com.freescale.a2dpsinkapp`, AOSP apps. There is **no file manager**; install APKs with ADB. |
| Media | 97 ringtones and UI sounds are present. No speaker is connected. |

## Physical / mounting notes from the community

- VESA 100×100 on the back. Mounts that people say work:
  - VideoSecu low-profile mount: <https://a.co/d/08zEhjIq>
  - Mount Plus 1070 ultra-slim flush mount: <https://www.amazon.com/dp/B0036LJSRQ>
  - IWORBOARD fixed mount: <https://www.amazon.com/dp/B0FB887FD8>
  - MOUNT-PRO rolling stand (WMP1117B): <https://www.walmart.com/ip/MOUNT-PRO-Mobile-TV-Stand-Rolling-TV-Stand-WMP1117B/17856419094>
- A 24×36" poster frame (<https://www.amazon.com/dp/B0BWYSRW35>) gives a nicer proportion but crops the sides slightly (Madelena).
- The panel glass is fragile. One unit was damaged by a dog, and E Ink's FAQ says a cracked panel shows as irregular lines or grids.
