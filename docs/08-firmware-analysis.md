# 08 · What's inside Avalue's factory images

The images were downloaded from `webdownload.avalue.com.tw` on 2026-12-10 (see [`firmware/README.md`](../firmware/README.md)) and analysed offline.
- Kernels were extracted from `boot.img`, then the LZO `zImage` was decompressed. Strings were searched in the decompressed `vmlinux`.
- Ramdisks were unpacked from the gzip'd newc cpio.

Nothing here was run on hardware.

## Android, True-Flat / TTx (2021-03-25)

`MFG-Tools-20210325(Android_2G_180_eMMC)_TTx.zip`

| Item | Value |
|---|---|
| Readme | "Android 5.1 with individual partition for waveform storage. Display direction = 180 degree. For ED420TTx series products." |
| Kernel | `Linux version 3.14.52-141251-gad39c2546e4a-dirty (avalue@avalue-ESC510-G4-SFF) (gcc 4.6.x-google 20120106) #109 SMP PREEMPT Wed Mar 24 16:20:21 CST 2021` |
| cmdline | `console=ttymxc0,115200 init=/init video=mxcepdcfb:ED060XH2C1,bpp=16 androidboot.console=ttymxc0 consoleblank=0 androidboot.hardware=freescale androidboot.selinux=disabled androidboot.dm_verity=disabled` |
| Board / U-Boot | `e9697imx700r`, `u-boot_e9697imx700r_emmc.imx` (MfgTool side: 4.1.15_2.0.0 BSP) |
| Flash list | `A6.0.1_1.0.1`, `VER=5.1.1_2.1.1`, `PART_NUM=einkv5_emmc_eng`, `MMCBLK=mmcblk2` |
| Waveforms shipped | `320_R322_TA0A02_ED420TT3S1_VB3300-RBA_TC.fw`, `320_R340_TA0D01_ED420TT3S1_VB3300-RBA_TC.fw` |
| Waveform install | `WAVEFORM_DEST=epdc_ED060XH2C1`: the 42" waveform is **renamed** to the 6" name the NXP driver was configured for |

The `ucl2.xml` list `A6.0.1_1.0.1` does the following:
1. Partitions with `mksdcard.sh`.
2. Writes U-Boot with `dd … bs=512 seek=2`.
3. `mkfs.ext4` on p4, p5, p6, p7 and **p10**.
4. Writes boot.img to p1 and recovery.img to p2.
5. Writes system to p5 with `simg2img`.

In the TTx image that OS list writes **no** waveform afterwards, which is why a separate waveform `.vbs` must follow. The `only-update-waveform` list mounts p10, then copies `<WAVEFORM_SRC>.fw` to `epdc_ED060XH2C1.fw` and `<WAVEFORM_TXT>.txt` to `wfver.txt`.

### Built-in drivers (decompressed kernel)

| Driver | Present? | Notes |
|---|---|---|
| `rtl88x2be` (Realtek RTL8822BE, PCIe) | ✅ built in | `v5.2.21.1_27105.20180315_COEX20180112-5959` |
| `bcmdhd` (Broadcom FullMAC) | ✅ built in | many references; AP6xxx modules |
| `ath10k` (QCA6174/9377) | ❌ | – |
| `ath6kl` | ❌ in kernel | a `/system/lib/modules/ath6k` directory exists (Discord) |
| `iwlwifi` (Intel) | ❌ | – |
| `btusb`, `hci_uart` | ✅ | BT transport present; whether Android uses it is untested |
| `mxc_epdc_fb` | ✅ | NXP EPDC framebuffer |
| i.MX PCIe host | ✅ | needed for the M.2 E-key slot |

`/system/lib/modules/*.ko` (`8821as.ko`, `bcmdhd.ko`, `cfg80211_realtek.ko`) carry vermagic **`3.14.52-141239-g56fac54`**.
That **doesn't match** the shipped kernel `3.14.52-141251-…`, so they're unlikely to load. The working Wi-Fi path is the built-in `rtl88x2be`.

### Ramdisk highlights

- `default.prop`: `ro.secure=0`, `ro.debuggable=1`, `persist.sys.usb.config=mtp,adb`.
- `init.freescale.rc`:
  - `setprop ro.adb.secure 1`, so ADB still needs RSA authorisation.
  - `wifi.interface=wlan0`.
  - Realtek supplicant services `rtw_suppl_con` and `rtw_supplc_adv` (running `/system/bin/rtl_wpa_supplicant`), plus stock `wpa_supplicant`/`p2p_supplicant`.
  - `dhcpcd_eth0` / `dhcpcd_wlan0`.
  - The `wifi_mac` service runs `/system/etc/check_wifi_mac.sh` (`class late_start`, oneshot).
  - Display: `ro.sf.hwrotation 0`, `ro.sf.lcd_density 240`, `ro.product.display eink`.
- `init.rc`:
  - Mounts p10 read-only at `/lib/firmware/imx/epdc/waveform`.
  - Runs the `flash_recovery` service, which executes `/system/bin/install-recovery.sh` (`class main`, oneshot). This is the usual hook for root boot scripts.
- `fstab.freescale` matches the partition map in [07](07-recovery-and-flashing.md#partition-map-emmc-mmcblk2-android-images); zram is 300 MB.

## Android, bezel / WF+OS (2020-10-06)

`MFG-Tools-20201006(Android_2G_180)_WFOS.zip`

| Item | Value |
|---|---|
| Readme (zh) | A single `.vbs` (the readme says `V220_C299_EA0701.vbs`; the zip ships `vbs\eink-v5\5.1.1_emmc_C299_EA0701.vbs`) flashes OS **and** waveform: list `A6.0.1_1.0.1` formats p10 and then writes `V220_C299_EA0701_ED420TE1T2_CTC.fw`. First boot takes ~3:20. Verify with `cat /proc/version` (ends `Tue May 19 14:13:04 CST 2020`) and `cat /lib/firmware/imx/epdc/waveform/wfver.txt` (`V220_C299_EA0701_ED420TE1T2_CTC`). Defaults: 240 PPI, huge font, no screen lock, unknown sources on, stay awake, animations off. |
| Kernel | `3.14.52-141255-gabcac92d52aa-dirty … #12 SMP PREEMPT Tue May 19 14:13:04 CST 2020` |
| cmdline | as above, plus `fbcon=rotate:2 no_console_suspend` |
| Panel / waveform | **ED420TE1T2**, `V220_C299_EA0701` |
| Wi-Fi | the same `rtl88x2be v5.2.21.1` and `bcmdhd`, built in; no ath10k |

## Linux, TE1 (2021-11-18)

`MFG-Tools_20211118(Linux_2G_180_eMMC)_TE1.zip`

- Board `e9697imx704r`, NXP **4.1.15_2.0.0** BSP. Rootfs `imx7d-x11-qt5-4.1.15_2.0.0.tar.bz2` (Yocto, X11 + Qt5).
- `mksdcard.sh` makes **two partitions**: 500 MB vfat (zImage + dtb) and ext4 for the rest. This **wipes Android and the p10 waveform**.
- `customized.tar.gz` includes:
  - `epdc_ED420TE1T1.fw`: the waveform for a **TE1** panel. TT3 owners would need their own.
  - `avalue_epdc_launch` + `Avalue_EPD_Boot.pnm` (boot splash app), `main.service`, `avalue-mount.service`.
  - Wi-Fi/BT:
    - `88x2be.ko` (RTL8822BE)
    - `bcmdhd.ko` for an **AP6398** (BCM4359) module, plus its firmware and nvram
    - RTL8822B BT firmware (`rtl_bt/rtl8822b_fw.bin`, `rtl8822b_config.bin`)
    - `btrtl.ko` / `btusb.ko`
  - `touchscreen.rules`, `gpio.sh`, `audio.sh`.
- `run.sh` in the board folder can **burn MAC fuses** (`fsl_pg mac.txt`) through the `MAC` flash list.
  The `normal` list does **not** call it. Don't run the MAC list.

This is probably the Linux release Guillaume spotted on Avalue's site (he took it for Buildroot). It is actually Yocto, and it's the most practical starting point for a non-Android OS on these boards.

## Takeaways

1. **Wi-Fi:** RTL8822BE is Avalue's chip across Android and Linux images. Its driver is built into every Android kernel.
2. **Waveform:** it is panel-specific, lives on p10, is renamed to `epdc_ED060XH2C1.fw`, and is **erased by a full flash**. Back it up.
3. **Your unit:** a "March 2021" kernel most likely means the TTx image. Confirm with `/proc/version` and `wfver.txt`.
