# Reference material

The vendor documents behind these notes. They are Avalue's and E Ink's, so this repo links to them rather than hosting copies.
(Locally, `reference/` holds downloaded copies and text extractions for grepping; `.gitignore` keeps everything except this README out of git.)

| Document | What's in it | Link |
|---|---|---|
| EMX-IMX7 user manual | Connectors, jumpers (J7 gate voltage, J39 boot media, J40 boot/programming), JUART1 pinout | [E Ink shop](https://shopkits.eink.com/en/download/02230202178d474233/User%20Manual%20-%20EMX-IMX7%20Reflective%20Electrophoretic%20Display%20System%20Board.pdf) |
| EMX-IMX7 specification | Mainboard spec sheet | [E Ink shop](https://shopkits.eink.com/en/download/0223020217l4472545/Specification%20-%20EMX-IMX7%20Reflective%20Electrophoretic%20Display%20System%20Board.pdf) |
| EPD-42T communication board specification | Product spec for the EPD-42T | [E Ink shop](https://shopkits.eink.com/en/download/02230203144s163883/Specification%20-%2042''%20EPD-42T%20Communication%20Board.pdf) |
| EMX-IMX7 (EPD-42T) OS Programming Guide | MfgTool flashing steps | [Avalue](https://webdownload.avalue.com.tw/wiki/EPD/IMX7/EMX-IMX7_(EPD-42T)_OS_programming_Guide.pdf) |
| FAQ: troubleshooting EPD-42T bezel-type products | Dead-unit checklist | [Avalue](https://www.avalue.com/en/support/faq/General/How-to-trouble-shoot-EPD-42T-bezel-type-series-products) |
| EMX-IMX7 wiki (offline) | OS image downloads and notes | [Wayback Machine, 2026-06-10](http://web.archive.org/web/20260610213847/https://wiki.avalue.com.tw/doku.php?id=emx-imx7) |
| Salt driving board (VB3300-RBA) user manual | E Ink's USB TCON for the 42" panel family. **Not** the controller in these units; useful for panel specs | [E Ink shop](https://shopkits.eink.com/en/download/0223010518z0463566/User%20Manual%20-%20Salt%20Driving%20Board%20for%2042''%20monochrome%20ePaper%20Display%20(VB3300-RBA).pdf) |

Avalue's factory images (with their readmes, `.vbs` scripts, `ucl2.xml` and init files) are listed with checksums in [`firmware/README.md`](../firmware/README.md).
