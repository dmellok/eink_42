# 02 · First boot, AdSign and ADB

## What you need

- A 12 V DC supply (see [hardware → power](01-hardware.md#power)). Units often arrive **without** one.
- A micro-USB **data** cable.
- `adb` on your computer. On macOS: `brew install android-platform-tools`.
- Optionally a USB keyboard and mouse. There is **no touch screen** on the EPD-42S units.

## 1. Power on

Plug in 12 V. The **green LED** on the back means the unit is powered.
The stock signage app, **22Miles AdSign**, boots into a QR-code registration screen.

## 2. Get past AdSign

**Option A: buttons and keyboard (no computer)**
1. Hold **Vol+ + Vol− + Power**, then press the **Home** circle on the bezel to drop to the Android home screen [Reported].
   Some people needed several tries, and one person just left it cycling until it landed in Android.
2. Plug in a USB keyboard and mouse to navigate.

**Option B: ADB (recommended)**
```sh
adb devices                       # the board enumerates over the micro-USB OTG port
adb shell pm disable-user com.miles22.adsign
# undo with: adb shell pm enable com.miles22.adsign
```
`adb shell` is **already root** (this is an `eng` build). There is no `su` dance.

**Option C: factory reset** from Android Settings. One member (solrb) confirms this removes AdSign without bricking anything.
An earlier report suggested it could delete the display app. The ADB route is lower risk.

> If the unit never enumerates on USB at all, see [recovery](07-recovery-and-flashing.md).
> ADB authorisation can also be a problem: the RSA "allow" dialog must be accepted on screen,
> which is hard when the UI is wedged.

## 3. Ethernet quirks (stock firmware)

- Out of the box, Ethernet reportedly only comes up if you hold **Vol+ and Vol−** while powering on.
- Android's `EthernetService` can get stuck in `OBTAINING_IPADDR`. Apps then see `ENETUNREACH` even though the shell has an IP.
- Plugging Ethernet in **before** the display has booted makes this more likely [Reported].

Fixes reported by the community:
```sh
# kick DHCP and the interface so Android re-runs its ethernet init
adb shell dhcpcd -k eth0
adb shell ifconfig eth0 down
adb shell ifconfig eth0 up
```
Persistent fix (andymassey): edit `/system/etc/dhcpcd/dhcpcd.conf` to set `timeout 60` and `reboot 0`.
Then add a hook that bounces `eth0` if there's no IP after 20 s.
See [networking](03-networking-wifi.md#ethernet-reliability-on-the-stock-build) for the long-term story. The short version is that a reboot is the only fix that always works.

Fixed IP: Avalue's own FAQ says Android needs their `MFG-Tools-20230119(Android_2G_180_eMMC)_FixedIP` image for static IP.
That image is **not** on the public wiki. With root you can still set addresses by hand (`ifconfig`/`ndc`), but Android's ConnectivityManager may not believe you.

## 4. Useful first ADB commands

```sh
adb shell getprop ro.build.display.id        # expect sabresd_7d_eink-eng 5.1.1 2.1.0-ga-rc3
adb shell getprop ro.build.type              # eng
adb shell id                                 # uid=0(root)
adb shell wm size; adb shell wm density      # 2880x2160, 240
adb shell ls /system/lib/modules/
adb shell lsmod
adb shell pm list packages -f
adb shell df

# make ADB-over-TCP persistent (eng build): survives reboots
adb shell 'echo "persist.adb.tcp.port=5555" >> /data/local.prop'
adb shell setprop persist.adb.tcp.port 5555
# then: adb connect <display-ip>:5555
```
`scripts/collect-device-info.sh` in this repo runs a read-only version of all of this and saves the output to `device-dumps/`.

## 5. Install apps

There is no file manager in the Avalue image. Use:
```sh
adb install some.apk
```
or drag files over **Android File Transfer** (macOS) / MTP on the micro-USB port.
FAT-formatted microSD cards reportedly don't mount.

## 6. Keep the screen in landscape

**Do not force OS rotation.** Setting `ro.sf.hwrotation=270` in `/system/build.prop` does rotate the UI.
However, it **skews or fractures rendering in custom apps and WebView**; only the built-in Browser is unaffected (mmakes, tuxguy, braincore, issackelly).
SurfaceFlinger has also crashed when portrait was forced (layuso).
Rotate content in your renderer or CSS instead. Tesserae already does this server-side.

For reference, the OS-level knobs are:
```sh
# DON'T, unless you're experimenting:
#   /system/build.prop: ro.sf.hwrotation=270   (overrides init.freescale.rc default)
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 0      # 2 = upside-down
```

## 7. Set your app as the home screen (kiosk)

`cmd package set-home-activity` (suggested in some guides) does **not** exist on Android 5.1. It was added in 7.0. Your options are:
- Give your app a `HOME` + `DEFAULT` intent filter, then pick it under Settings → Home (or in the "Complete action using" prompt after pressing Home). Or
- Add a `BOOT_COMPLETED` receiver that launches your activity. The Tesserae EPD-42S client and the patched OpenDisplay app both do this.
