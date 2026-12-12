# Sources

Confidence tags used across the docs:
- **[Official]**: Avalue or E Ink documentation, or Avalue's factory images.
- **[Measured]**: read from a device or image by someone in the community, or by this repo's analysis.
- **[Reported]**: one or more community members said it works.
- **[Unverified]**: our inference.

## Avalue
- Product page, EPD-42T: https://www.avalue.com/en/product/Digital-Paper/Public-Display-Solution/EPD-42T
- FAQ, "How to trouble-shoot EPD-42T bezel type series products": https://www.avalue.com/en/support/faq/General/How-to-trouble-shoot-EPD-42T-bezel-type-series-products
- EMX-IMX7 wiki (now offline; archived): http://web.archive.org/web/20260610213847/https://wiki.avalue.com.tw/doku.php?id=emx-imx7
- Image and download host (live 2026-12-10): `https://webdownload.avalue.com.tw/wiki/EPD/IMX7/…`. Full URLs are in [`firmware/README.md`](../firmware/README.md).
- E Ink shop listing for the EMX-IMX7 (mentions 2× speaker connectors): https://shopkits.eink.com/en/product/detail/Avalue-EMX-IMX7
- E Ink Salt driving board manual (VB3300-RBA; a **different** TCON from the one in these units): https://shopkits.eink.com/en/download/0223010518z0463566/User%20Manual%20-%20Salt%20Driving%20Board%20for%2042''%20monochrome%20ePaper%20Display%20(VB3300-RBA).pdf
- HIMSS25 demo video: https://www.youtube.com/shorts/33iMwHFm5LM

## WiFi
- SparkLAN WNFT-234ACN(BT), RTL8822BE: https://www.sparklan.com/product/wnft-234acnbt-rtl8822be-mu-mimo-m-2-module/
- EmbeddedWorks listing of the same module: https://embeddedworks.net/product/wlan734/
- SparkLAN WNFT-237ACN(BT), RTL8822CE (a different chip): https://www.sparklan.com/product/wnft-237acnbt-rtl8822ce-mu-mimo-m-2-module/
- Community-confirmed generic RTL8822BE card: https://www.amazon.com/dp/B08523PMY1

## Community
- **42inch Brain Trust** Discord (members only). Used as a reference: findings are paraphrased and credited by handle, and no messages are reproduced.
- r/eink thread: https://www.reddit.com/r/eink/comments/1rru7zd/
- andygmassey/HR018-e-newspaper (MIT): https://github.com/andygmassey/HR018-e-newspaper
- tuxguy / rlaltrello `monitor_nic.sh`: https://gist.github.com/rlaltrello/a0f92659abcf3af8637adee53db584d1
- balloob/opendisplay-android: https://github.com/balloob/opendisplay-android
- balloob/home-assistant-addons (OpenDisplay WiFi, Puppet): https://github.com/balloob/home-assistant-addons
- BuilderBench/Tesserae-EPD-42S (layuso): https://github.com/BuilderBench/Tesserae-EPD-42S
- nktnet1/webview-kiosk: https://github.com/nktnet1/webview-kiosk
- Fully Kiosk Browser 1.59.2: https://www.fully-kiosk.com/files/2025/10/Fully-Kiosk-Browser-v1.59.2.apk

## Tesserae
- https://tesserae.ink/ · https://docs.tesserae.ink/ · https://github.com/dmellok/tesserae
- Code references in [06](06-tesserae.md) are to commit `800a0d86` (2026-12-04): `app/quantizer.py`, `app/rest_api.py`, `app/hardware_catalog.py`, `devices/circuitpython_generic/device.json`, `renderers/trmnl_png_gray16/renderer.py`.
