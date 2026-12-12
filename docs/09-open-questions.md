# 09 · Open questions

Each item lists what would settle it. Most can be answered in minutes with `scripts/collect-device-info.sh` on a real unit.

| # | Question | Why it matters | How to settle it |
|---|---|---|---|
| 1 | Do the EPD-42S community units run Avalue's **TTx (2021-03-24)** image? | Decides which image and waveform are safe to reflash | `adb shell cat /proc/version`. A match on `…-141251-gad39c2546e4a-dirty #109` confirms it |
| 2 | Which **panel and waveform** do they have: ED420TT3 (R322 or R340) or ED420TE1? | A wrong waveform gives bad greys or ghosting | `adb shell cat /lib/firmware/imx/epdc/waveform/wfver.txt` |
| 3 | Are there **antenna pigtails** behind the two dust-covered ports? MHF4 or U.FL? | Wi-Fi range with the internal card | Open the rear cover and look |
| 4 | Does **Bluetooth** on the RTL8822BE card work under Android? | BT is built into the kernel (`btusb`) and `a2dpsinkapp` exists, but no one has tried it | Settings → Bluetooth; `dmesg \| grep -i bt` after fitting the card |
| 5 | Does the `View.postInvalidate(int)` patch exist on **your** unit? | Real GC16 greys and ghost control | `Epd.available()` from [04](04-display-epdc.md), or `adb shell` + `dexdump` of `framework.jar` |
| 6 | Is **wlan0** more stable than eth0 over weeks? | Removes the need for the watchdogs and bridges | Soak test with a reachability log |
| 7 | **Power draw** at idle and during a GC16 flash | PSU sizing, battery/PoE options (layuso wants off-PoE) | Inline DC power meter. Spec says 12 V 5 A max; people use 2–2.5 A supplies |
| 8 | Android **9** image for this board | Avalue says it has a bug; unknown whether it keeps the refresh-mode API | Ask Avalue support |
| 9 | Does the Avalue mode → kernel `MXCFB_SEND_UPDATE` waveform mapping matter? | Direct, faster partial updates from a native helper | Decompile the patched `framework.jar`, or `strace` an `invalidate(101)` |
| 10 | Will the **Linux TE1/TTx** image run on an EPD-42S with a TT3 panel if the TT3 waveform is supplied? | Path to a modern browser or a Debian chroot | Test on µSD (non-destructive) once someone has the TT3 waveform backed up |
| 11 | Does the Tesserae **`avalue_epd_42s`** kind plus the patched client give clean 16-grey output? | Main goal of this repo | Follow [06](06-tesserae.md) on a real unit |
| 12 | Is the "EPD-42S-SIDA0-01R" variant just a no-touch EPD-42T, or a different board revision? | Whether Avalue's EPD-42T docs apply fully | Compare the board silkscreen and revision with the EMX-IMX7 manual |
