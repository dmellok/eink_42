# 07 · Backup, recovery and reflashing

You **don't need this page** to set up WiFi or Tesserae; both work on the stock image.
It's here in case a unit breaks, or if you later want a different OS.

> **Read this before reflashing anything.**
> - Avalue's full OS flash **formats the waveform partition (`mmcblk2p10`)**. The waveform is panel-specific.
>   Back up p10 and `wfver.txt` first, or know exactly which waveform `.vbs` matches your panel.
> - **Never run the `MAC` list in `ucl2.xml`.** It burns the i.MX7 MAC-address OTP fuses, which is irreversible.

## 0. Back up a working unit first (ADB, root)

Do this on day one while the unit still works. It only needs ~3.5 GB of free space on your computer.

```sh
mkdir -p device-dumps/backup && cd device-dumps/backup
adb shell cat /proc/partitions > partitions.txt
adb shell ls -l /dev/block/platform/*/by-name/ > by-name.txt 2>/dev/null
adb shell cat /lib/firmware/imx/epdc/waveform/wfver.txt > wfver.txt
adb pull /lib/firmware/imx/epdc/waveform/ waveform/            # the .fw file(s) + wfver.txt
# raw partition images (adb exec-out avoids CRLF mangling):
for p in 1 2 5 7 8; do adb exec-out "dd if=/dev/block/mmcblk2p$p bs=1M 2>/dev/null" > mmcblk2p$p.img; done
# boot, recovery, system, device, misc. /data (p4) is big and personal; skip unless you need it.
shasum -a 256 *.img > SHA256SUMS
```

The `device-dumps/` directory is git-ignored. It can contain your MAC addresses and tokens.

## Partition map (eMMC `mmcblk2`, Android images)

From `mksdcard.sh` and `fstab.freescale` in Avalue's 2021 image:

| Part | Name | Size | Contents |
|---|---|---|---|
| p1 | boot | 16 MB | Android boot.img (kernel + ramdisk) |
| p2 | recovery | 16 MB | recovery.img |
| p3 | extended | – | container |
| p4 | data | rest | `/data` (~3.6 GB) |
| p5 | system | 800 MB | `/system` (ext4, from sparse image) |
| p6 | cache | 512 MB | `/cache` |
| p7 | device | 8 MB | `/device` |
| p8 | misc | 6 MB | misc |
| p9 | datafooter | 2 MB | crypto footer |
| **p10** | **AVALUEDATA** | 2 GB | **waveform**, mounted read-only at `/lib/firmware/imx/epdc/waveform` |

U-Boot is written raw at a 1 KiB offset (`dd … bs=512 seek=2`).

## 1. Debug console (UART): the real rescue path

- Header **JUART1**: JST-PH 2.0 mm, 4-pin. **Pin 1 = +5 V, do not connect**; pin 2 TX, pin 3 RX, pin 4 GND. 3.3 V logic.
- **115200 8N1**: `console=ttymxc0,115200`.
- Guillaume used pre-crimped JST-PH 2.0 4-pin leads (Amazon B0DWXXPF7H) with a USB-TTL adapter.
  He called the header "JTAG", but what he describes is the serial console into U-Boot.

**Guillaume's rescue of balloob's "dead" unit** (May 2026). The unit stayed white, showed no ADB, and made no DHCP request:
1. He connected the serial console and interrupted autoboot at the U-Boot prompt.
2. He exposed the eMMC to his computer as USB mass storage from U-Boot (`ums 0 mmc 2` style; the exact syntax depends on the U-Boot build).
3. He ran `fsck` on the corrupted ext4 partition, took a full backup, and fixed things up. That gave him root access, and the unit booted again.
4. A leftover tombstone showed `dlopen failed: can't read file "/system/lib/hw/hwcomposer.imx7.so": I/O error`. That is eMMC/filesystem corruption in `/system`.

Later it was crashing again. Guillaume's conclusion was to reflash from a fresh image after taking a backup.

## 2. Reflashing with NXP MfgTool (official method)

This follows Avalue's [*EMX-IMX7 (EPD-42T) OS Programming Guide*](https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EMX-IMX7_(EPD-42T)_OS_programming_Guide.pdf).

1. Open the I/O box on the back, where the main board is. You need a Phillips #1 screwdriver.
2. Set **J40** to **programming mode, 1-3 + 4-6**, and remove any microSD card.
   Normal **boot mode is 3-5 + 2-4**. Leave J39 on eMMC.
3. Connect the board's **micro-USB OTG port** to a Windows PC, then apply 12 V.
   It enumerates as an HID device in serial-download mode.
4. Run the `.vbs` for your image from the extracted zip, e.g. `vbs\eink-v5\5.1.1_2.1.1-emmc-eng.vbs`, then click **Start**.
   **Cancel** any Windows "format this drive?" pop-ups.
5. When it shows *Done*, click **Stop** before unplugging, so filesystems unmount cleanly.
6. Remove power, set **J40 back to 3-5 + 2-4**, and power on. The first boot is slow; about 3 min 20 s on the 2020 image.

The zips also contain a Linux x86-64 `mfgtoolcli` and `libMfgToolLib.so`. Using them is untested; Windows `MfgTool2.exe` is the documented path.

### Which image?

| Image | Panel / variant | What the .vbs does | Size |
|---|---|---|---|
| `MFG-Tools-20210325(Android_2G_180_eMMC)_TTx.zip` | **EPD-42T-B1 True-Flat, ED420TT3** | `5.1.1_2.1.1-emmc-eng.vbs` flashes OS and **formats p10**. Then run **one** of `ED420TT3_R322_TA0A02.vbs` / `ED420TT3_R340_TA0D01.vbs` to write the waveform | 216 MB |
| `MFG-Tools-20201006(Android_2G_180)_WFOS.zip` | EPD-42T bezel, **ED420TE1T2** | `vbs\eink-v5\5.1.1_emmc_C299_EA0701.vbs` flashes OS **and** waveform in one go (the readme calls it `V220_C299_EA0701.vbs`) | 214 MB |
| `MFG-Tools-20200519(Android_1G_180).zip` | early 1 GB RAM boards | not downloaded | – |
| `MFG-Tools_20211118(Linux_2G_180_eMMC)_TE1.zip` | Linux (Yocto X11/Qt5, kernel 4.1.15), ED420TE1T1 waveform | **Repartitions to vfat + ext4, so Android and p10 are gone** | 464 MB |
| `MFG-Tools_20211126(Linux_2G_270_eMMC)_TTx.zip` | Linux, portrait (270°), TTx | not downloaded | – |
| `MFG-Tools-20230119(Android_2G_180_eMMC)_FixedIP` | Android with static-IP support | **not public**; ask Avalue | – |

All download URLs are in [`firmware/README.md`](../firmware/README.md).
The Avalue wiki itself is offline, but `webdownload.avalue.com.tw` still serves the files.

**Which is yours?** The community units report a 3.14.52 kernel built by Avalue in March 2021, which matches the TTx image's `#109 … Mar 24 2021` kernel. That suggests **TTx**, but it's unconfirmed.
Before reflashing, check:
```sh
adb shell cat /proc/version
adb shell cat /lib/firmware/imx/epdc/waveform/wfver.txt
```
If `wfver.txt` names `ED420TT3…`, use TTx plus the **matching** waveform revision (R322 or R340).
If it names `ED420TE1…`, you have a TE1 panel and need the WFOS image or your backed-up waveform.

**Putting your own waveform back** after an OS flash: run the `only-update-waveform` list with your backed-up file, or as root copy it into p10 and reboot:
```sh
adb shell mount -o rw,remount /lib/firmware/imx/epdc/waveform
adb push epdc_ED060XH2C1.fw /lib/firmware/imx/epdc/waveform/
adb push wfver.txt /lib/firmware/imx/epdc/waveform/
adb reboot
```

## 3. microSD boot (alternative)

The TTx readme describes programming a microSD card:
- Remove the J39 jumpers.
- Power the board, **then** insert the card.
- Run the SD `.vbs`. It is mentioned in the readme but missing from the zip.

Afterwards set J39/J40 to boot from µSD. This lets you test an image without touching eMMC. [Untested by the community]

## 4. Lessons from bricked units

- **balloob**: the unit rebooted twice a day, then more often, then stuck white with no USB enumeration. The cause was ext4 corruption (see §1).
  A crash-looping app plus a watchdog reboot every ~12 h *looks* like this at first. Try `pm disable-user <pkg>` over ADB before assuming hardware failure.
- The **ADB authorisation** dialog has to be accepted on screen. Despite the `eng` build, `init.freescale.rc` sets `ro.adb.secure 1`, so RSA auth is enforced.
  A unit whose UI never renders can't authorise a new computer.
  - Authorise your computer **while things work**.
  - On this `eng` build you can also pre-seed `/data/misc/adb/adb_keys` with your `~/.android/adbkey.pub` over an existing session.
- Avalue's FAQ checklist for a dead unit:
  1. Is the PSU output OK?
  2. Is the LED green?
  3. Are the boot-mode jumpers right for the boot media (eMMC/µSD)?
  4. Is the OS programmed correctly?
  5. Is it the right OS version?
- The LED shows **red** while Power+Vol are held at power-on, and green otherwise (Guillaume).
