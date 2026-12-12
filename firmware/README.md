# Firmware: Avalue factory images

Nothing from Avalue is committed: `.gitignore` excludes the images, the guide PDF and anything extracted. They are large, and they are Avalue's to distribute.
Download them yourself and check them against `avalue/SHA256SUMS`.

The Avalue wiki that linked these files is offline. The download host still served them on 2026-12-10.

| File | For | Size (bytes) | URL |
|---|---|---:|---|
| `EMX-IMX7_(EPD-42T)_OS_programming_Guide.pdf` | MfgTool flashing steps (J40 jumpers) | 239 387 | https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EMX-IMX7_(EPD-42T)_OS_programming_Guide.pdf |
| `MFG-Tools-20210325(Android_2G_180_eMMC)_TTx.zip` | EPD-42T-B1 True-Flat (ED420TT3), Android 5.1, 180° | 216 367 451 | https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EPD-42T-B1/Android/MFG-Tools-20210325(Android_2G_180_eMMC)_TTx.zip |
| `MFG-Tools-20201006(Android_2G_180)_WFOS.zip` | EPD-42T bezel (ED420TE1T2), Android 5.1, OS + waveform | 214 042 542 | https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EPD-42T/Android/MFG-Tools-20201006(Android_2G_180)_WFOS.zip |
| `MFG-Tools_20211118(Linux_2G_180_eMMC)_TE1.zip` | Linux (Yocto 4.1.15, X11/Qt5), TE1 panel, 180° | 464 095 576 | https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EPD-42T/Linux/MFG-Tools_20211118(Linux_2G_180_eMMC)_TE1.zip |
| *(not downloaded)* `MFG-Tools_20211126(Linux_2G_270_eMMC)_TTx.zip` | Linux, TTx, 270° (portrait) | – | https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EPD-42T-B1/Linux/MFG-Tools_20211126(Linux_2G_270_eMMC)_TTx.zip |
| *(not downloaded)* `MFG-Tools-20200519(Android_1G_180).zip` | early 1 GB boards | – | https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EPD-42T/Android/MFG-Tools-20200519(Android_1G_180).zip |
| *(not downloaded)* `E158BIMX7E0R_1GB.zip` | early Linux, 1 GB | – | https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EPD-42T/Linux/E158BIMX7E0R_1GB.zip |

```sh
cd firmware/avalue
curl -fLO 'https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EPD-42T-B1/Android/MFG-Tools-20210325(Android_2G_180_eMMC)_TTx.zip'
shasum -a 256 -c SHA256SUMS --ignore-missing
```

What's inside each image is covered in [docs/08-firmware-analysis.md](../docs/08-firmware-analysis.md); how to flash is in [docs/07-recovery-and-flashing.md](../docs/07-recovery-and-flashing.md).
The docs quote the relevant lines from the images' readmes, `.vbs` files, `ucl2.xml`, `mksdcard.sh` and init scripts; unzip an image to see them in full.
