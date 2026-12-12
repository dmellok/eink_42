# Tesserae integration files

| File | What | Status |
|---|---|---|
| [`hardware/avalue/epd_42s.json`](hardware/avalue/epd_42s.json) | Catalog entry adding kind `avalue_epd_42s`: the `circuitpython_generic` REST flow plus the `trmnl_png_gray16` renderer, 2880×2160 `gray_16` | Loads cleanly in Tesserae `800a0d86` (`discover_hardware` and `device_loader.discover`, no errors). **Not tested on a panel.** |

To try it on a Tesserae install:
```sh
cp tesserae/hardware/avalue/epd_42s.json <tesserae>/hardware/avalue/epd_42s.json
# restart Tesserae; "Avalue EPD-42S / EPD-42T" appears in the kind picker
```

A client has to pair with `"kind": "avalue_epd_42s"` for the entry to take effect. The client changes are in [docs/06-tesserae.md §3](../docs/06-tesserae.md#3-client-patches-against-builderbenchtesserae-epd-42s).
