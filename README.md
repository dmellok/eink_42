# Avalue EPD-42 (42" E Ink) notes: Tesserae on Android, plus WiFi

Notes, analysis and tooling for the **Avalue EPD-42S / EPD-42T** 42" E Ink signage panels sold second-hand in 2026:
- 2880×2160, 16 grey levels
- NXP i.MX7D with 2 GB RAM / 8 GB eMMC
- Android 5.1.1 (`eng` build, root ADB)

The material comes from Avalue's documents and factory images, offline analysis of those images, and community findings from the *42inch Brain Trust* Discord. The Discord findings are paraphrased and credited; no messages are reproduced.

## TL;DR

**WiFi:** fit an **RTL8822BE** M.2 2230 E-key card in the internal slot (M2KE1). Avalue's Android kernels have the `rtl88x2be` driver **built in**, so you need no flashing.
- The generic Amazon **B08523PMY1** card is confirmed working by two community members.
- Avalue's own SparkLAN WNFT-234ACN(BT) also uses RTL8822BE. The Discord thought it was QCA6174A, which would have needed ath10k.
- Bring an M.2 screw, and check the antenna pigtails.
- No-hardware fallback: a GL.iNet Mango bridge on the RJ45.

→ [docs/03-networking-wifi.md](docs/03-networking-wifi.md)

**Tesserae:** layuso's Android client ([BuilderBench/Tesserae-EPD-42S](https://github.com/BuilderBench/Tesserae-EPD-42S)) already does REST pairing and frame polling. Out of the box it has three blockers:
1. It requires **HTTPS**, so a default `http://…:8765` server can't be used.
2. It pairs as `circuitpython_generic`, whose renderer has **no `gray_16` palette**. Frames come out Spectra-6 colour-dithered.
3. It never calls Avalue's **`postInvalidate(101)`**, so you don't get full 16-grey GC16 refreshes.

This repo has:
- a validated Tesserae catalog entry, [`tesserae/hardware/avalue/epd_42s.json`](tesserae/hardware/avalue/epd_42s.json) (kind `avalue_epd_42s` → `trmnl_png_gray16`)
- the client patches, and a step-by-step setup

→ [docs/06-tesserae.md](docs/06-tesserae.md)

**No reflashing needed.** Both goals work on the stock Android image: WiFi is a hardware add-on, and the Tesserae client is a normal `adb install`.
First, run `scripts/collect-device-info.sh` (read-only) to confirm your unit's kernel and waveform.

Reflashing is only for recovering a broken unit or moving to another OS. If you ever do it, back up the waveform partition **p10** first, because a full reflash erases it → [docs/07](docs/07-recovery-and-flashing.md).

## Docs

| | |
|---|---|
| [01 · Hardware](docs/01-hardware.md) | Variants, specs, ports, power supplies, jumpers, UART pinout |
| [02 · First boot & ADB](docs/02-first-boot-and-adb.md) | Getting past AdSign, Ethernet quirks, ADB basics, kiosk setup |
| [03 · Networking & WiFi](docs/03-networking-wifi.md) | Which M.2 card, fitting, verifying, bridges, Ethernet watchdogs |
| [04 · Display / EPDC](docs/04-display-epdc.md) | Avalue refresh modes (1/4/34/97/98/100/101), reflection helper, greyscale, ghosting, rotation |
| [05 · Software options](docs/05-software-options.md) | OpenDisplay/Puppet, HR018 newspaper, Fully Kiosk, WebView Kiosk, TLS/Let's Encrypt fix |
| [06 · Tesserae](docs/06-tesserae.md) | Client review, gaps, patches, catalog entry, setup steps |
| [07 · Recovery & flashing](docs/07-recovery-and-flashing.md) | Backups, partition map, UART rescue, MfgTool, which image |
| [08 · Firmware analysis](docs/08-firmware-analysis.md) | What's inside Avalue's Android and Linux images |
| [09 · Open questions](docs/09-open-questions.md) | What's still unknown and how to settle it |
| [Sources](docs/sources.md) | Links and confidence tags |

## Layout

```
docs/          the write-up (start with README → 02 → 03 → 06)
tesserae/      drop-in Tesserae catalog entry for the panel
scripts/       collect-device-info.sh: read-only ADB dump into device-dumps/
reference/     links to the Avalue and E Ink manuals (the files themselves stay local, git-ignored)
firmware/      download table and SHA256SUMS for Avalue's images (the images themselves are git-ignored)
```

## Status

The kernel driver findings, image contents and Tesserae catalog validation come from offline analysis done on 2026-12-10.
Nothing here has been run on this particular panel yet. Facts are tagged **[Official] / [Measured] / [Reported] / [Unverified]** throughout.
