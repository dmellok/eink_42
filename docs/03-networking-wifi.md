# 03 · Networking: built-in WiFi, bridges and Ethernet reliability

**TL;DR**
- Fit an **RTL8822BE** M.2 2230 E-key card in the internal slot. The driver is **already built into the stock kernel**, so you need no flashing and no kernel work.
- The community-confirmed card is a generic RTL8822BE, Amazon **B08523PMY1** (reported by issackelly 2026-11-07, confirmed by tuxguy 2026-11-17).
- Then join your network from Android **Settings → Wi-Fi**.
- The Ethernet-to-WiFi bridge is the fallback and needs no hardware changes.

## Why RTL8822BE, and why the earlier "SparkLAN needs ath10k" conclusion was wrong

The Discord thread (April 2026) found these loadable modules on the device: `8821as.ko`, `bcmdhd.ko` and `cfg80211_realtek.ko`.
It found no `ath10k`, and concluded that the SparkLAN WNFT-234ACN(BT) card wouldn't work out of the box because it was assumed to be QCA6174A-based.
Two things in this repo's [firmware analysis](08-firmware-analysis.md) change that conclusion:

1. **The Wi-Fi driver that matters is built into the kernel (`zImage`), not shipped as a module.**
   - Both Avalue Android kernels contain the Realtek out-of-tree driver **`rtl88x2be` v5.2.21.1_27105.20180315** (RTL8822BE, PCIe), plus `bcmdhd`:
     - the 2021 True-Flat kernel `3.14.52-141251-gad39c2546e4a-dirty #109`
     - the 2020 bezel kernel `3.14.52-141255-gabcac92d52aa-dirty #12`
   - Neither kernel has `ath10k`.
   - The `.ko` files in `/system/lib/modules` were built against a *different* kernel (vermagic `3.14.52-141239-g56fac54`). They probably won't load at all; they look like leftovers.
2. **The SparkLAN WNFT-234ACN(BT) is RTL8822BE, not QCA6174A.**
   - SparkLAN's own product URL is `wnft-234acnbt-rtl8822be-mu-mimo-m-2-module`, and EmbeddedWorks lists it as Realtek RTL8822BE ([sources](sources.md#wifi)). It is now **EOL**.
   - So Avalue's documented card and the community's generic card use the same chip and the same built-in driver.
   - That fits onlynai's report on 2026-04-10 of connecting to Wi-Fi with a SparkLAN card.

The Android init scripts agree:
- `init.freescale.rc` sets `wifi.interface=wlan0`.
- It declares Realtek supplicant services, `rtw_suppl_con` and `rtw_supplc_adv`, which run `/system/bin/rtl_wpa_supplicant`, alongside the stock `wpa_supplicant` and `p2p_supplicant`.
- All of them use `/data/misc/wifi/wpa_supplicant.conf`.

## Card compatibility

| Card / chip | Bus | Result | Source |
|---|---|---|---|
| **Generic RTL8822BE** M.2 2230 E-key (Amazon B08523PMY1, "ASHATA") | PCIe | ✅ **Works**, two independent confirmations | issackelly, tuxguy (Discord, Nov 2026) |
| **SparkLAN WNFT-234ACN(BT)** (RTL8822BE) | PCIe | ✅ Works (onlynai); this is Avalue's documented card. EOL | Discord + SparkLAN |
| SparkLAN WNFT-237ACN(BT) (**RTL8822CE**) | PCIe | ❓ Different chip; the `rtl88x2be` driver won't bind it. Probably **no** | SparkLAN spec |
| RTL8821AENF / RTL8821AE | PCIe | ❌ Driver never loaded. `8821as.ko` is the **SDIO** variant | tuxguy |
| QCA6174A (any brand) | PCIe | ❌ No `ath10k` in the kernel | kernel analysis |
| Intel AX200/AX210, 9260, etc. | PCIe/CNVi | ❌ No `iwlwifi` (kernel 3.14 predates these cards anyway) | kernel analysis |
| USB WiFi dongles | USB | ❌ Probably not; no USB Wi-Fi drivers were found | Discord guide |

**Buy:** any **RTL8822BE**, **M.2 2230, A+E or E key** card. The chip must say *8822BE*: 8822CE, 8821CE and 8852BE are different chips.
The Linux image (see [08](08-firmware-analysis.md)) ships `88x2be.ko` *and* RTL8822B Bluetooth firmware. RTL8822BE is the chip Avalue standardised on.

## Fitting the card

1. Unplug power. Remove the rear cover. The EMX-IMX7 carrier board has the M.2 E-key slot **M2KE1** (PCIe), see [hardware](01-hardware.md).
2. **Bring a screw.** onlynai's unit had no M.2 retaining screw, so they borrowed one from a corner of the board. M.2 screws are usually **M2 × 3 mm** (pan-head or low-profile) [Unverified: measure yours].
3. Antennas:
   - The enclosure has **two dust-covered antenna ports**, and andymassey believes they are meant for this card.
   - Check whether your unit has **internal pigtails** from those ports to the slot. Units shipped without Wi-Fi may not.
   - M.2 cards use either **MHF4** (common on 2230 cards) or **U.FL/IPEX-1** connectors. Match the pigtail to the card, or buy MHF4-to-RP-SMA pigtails plus two dual-band antennas.
   - Without antennas the card still works at short range, but don't count on it.
4. Close up, power on, and go to **Settings → Wi-Fi**. With no touch screen, use a USB keyboard and mouse, or ADB (below).

### Verify from ADB

```sh
adb shell cat /proc/version                 # should be an Avalue 3.14.52 build
adb shell netcfg | grep -i wlan             # wlan0 should exist
adb shell dmesg | grep -iE 'rtw|rtl|8822|wlan' | head -40
adb shell getprop wifi.interface            # wlan0
adb shell dumpsys wifi | head -40
```

### Joining a network without touch

Android 5.1 has no `cmd wifi`. The options are:
- A **USB mouse and keyboard** in Settings → Wi-Fi. This is the easiest.
- `adb shell am start -a android.settings.WIFI_SETTINGS`, then drive it with `adb shell input keyevent …`.
- As root, write a network block to `/data/misc/wifi/wpa_supplicant.conf` and toggle Wi-Fi:
  ```sh
  adb shell svc wifi disable
  adb pull /data/misc/wifi/wpa_supplicant.conf .     # back it up first
  # append:  network={ ssid="YourSSID" psk="YourPassphrase" key_mgmt=WPA-PSK }
  adb push wpa_supplicant.conf /data/misc/wifi/wpa_supplicant.conf
  adb shell chown system:wifi /data/misc/wifi/wpa_supplicant.conf
  adb shell chmod 660 /data/misc/wifi/wpa_supplicant.conf
  adb shell svc wifi enable
  ```
  The path comes from the supplicant services in Avalue's `init.freescale.rc` (`-c/data/misc/wifi/wpa_supplicant.conf`).
  Settings → Wi-Fi is still the safer route. [Untested on hardware]

### Bluetooth

The SparkLAN and generic RTL8822BE cards include BT 4.2 over USB. Whether the Android image brings Bluetooth up on this board is **unknown**.
`com.freescale.a2dpsinkapp` is installed, and the Linux image ships `btrtl`/`btusb` plus `rtl8822b_fw.bin`.
See [open questions](09-open-questions.md).

## Option B: Ethernet-to-WiFi bridge (no internal changes)

Plug a small bridge into the RJ45. The panel then sees a normal wired link.

| Bridge | Notes |
|---|---|
| **GL.iNet GL-MT300N-V2 ("Mango")** | Community favourite; head_honcho preferred its software over the VONETS. **Can be powered from the panel's USB-A port.** Use it in bridge or "extender" mode. |
| VONETS VAP11N-300 (2.4 GHz) | Cheap. Some people found it fiddly; it needs the `dhcpcd -k` fix below. tuxguy ran his for days after moving to a quieter 2.4 GHz channel. |
| VONETS VAP11G-300 / VAP11AC | Confirmed working. |
| TP-Link WR802N / WR710N (client mode) | Works, but: (1) factory default runs its own DHCP and must be switched to **Client** mode; (2) client mode uses 3-address Wi-Fi framing, so **inbound connections (e.g. `adb connect`) fail**, and the display must dial out. Its radio flaps every few days (andymassey). |

## Ethernet reliability on the stock build

These are long-running problems, whether eth0 is a cable or a bridge.

1. **No DHCP at boot.** eth0 only comes up if Vol+/Vol− are held at power-on, or `EthernetService` sticks in `OBTAINING_IPADDR`. Fix:
   ```sh
   adb shell dhcpcd -k eth0; adb shell ifconfig eth0 down; adb shell ifconfig eth0 up
   ```
   That re-runs Android's Ethernet init, so `ConnectivityManager` gets real link properties. Without them, apps see `ENETUNREACH` even when the shell has a route.
2. **Lease or route loss after days.** Here is andymassey's ground truth, captured over ADB on 2026-06-09:
   - dhcpcd drops; eth0 stays up at L2 but has **no IPv4 address and no routes**, so even root has no network.
   - `netcfg eth0 dhcp` can **block** when the network is fully wedged.
   - Even when it returns, it only fills the main route table. Android 5.1 uses **netd per-network policy routing** (`ip rule` tables), so the app stays offline.
   - **Only a reboot reliably restores it.**
3. **DNS loss with the IP retained** (tuxguy, VONETS). Pin DNS through netd, e.g. `ndc resolver setnetdns eth0 "" <dns1> <dns2>`, or `setprop net.dns1 …`.

**Recommended watchdog.** Detect real reachability, and reboot. This is the pattern andymassey settled on in `net_watchdog.sh` ([HR018-e-newspaper](https://github.com/andygmassey/HR018-e-newspaper/tree/main/deploy/display)):
- Every 30 s, ping your server.
- After N consecutive failures, and only once a boot grace period has passed, run `reboot`.
- Nothing in the loop may block. Never call `netcfg eth0 dhcp` from the watchdog.

tuxguy's alternative tries to heal in place first, then falls back to `ndc interface clearaddrs eth0`, DNS re-pinning and keeping ADB-over-TCP on 5555 ([gist](https://gist.github.com/rlaltrello/a0f92659abcf3af8637adee53db584d1)).
That approach has reached 3–7 days unattended.

**Running scripts at boot as root.** Both of these hooks exist in the stock image:
- `/system/bin/install-recovery.sh`, which init runs as the `flash_recovery` service (`class main`, `oneshot`). andymassey uses it to start a supervisor that respawns `net_watchdog.sh`.
- `/system/etc/check_wifi_mac.sh`, which the `wifi_mac` service in `init.freescale.rc` runs at boot. The community guide puts its hook here, bouncing eth0 if there is no IP after 20 s.

Both live on `/system`. Remount it read-write with `adb remount`, or `adb shell mount -o rw,remount /system`, and **back up the original file first**.
Keep the scripts on `/data/local/tmp/` and only call them from the hook.

> With built-in Wi-Fi, most of the eth0 problems above go away. However, `wlan0` has not had the long-term soak testing eth0 has.
> Keep a reachability watchdog either way.

## Static IP

Avalue's FAQ says static IP on Android needs their `MFG-Tools-20230119(Android_2G_180_eMMC)_FixedIP` image, which is not public.
In practice: give the panel a **DHCP reservation** on your router.

## mDNS / discovery

Multicast is unreliable across cheap bridges. andymassey had to hard-code a fallback server because OpenDisplay's mDNS never got through his TP-Link bridge.
Any client you run should accept a **manually entered server URL** as well as discovery.
