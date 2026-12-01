# Mobile Product Artwork — Asset Handoff

The approved visual reference is the owner-provided portrait dashboard screenshot (1024 × 1536 px). The Flutter implementation is portrait-first and reflows the same visual hierarchy for a 360dp phone width.

## Destination

Extract the provided PNG pack inside `apps/banaras_pure_gold/`. It must create:

```text
assets/
  images/
    product_5l_jar.png
    product_1l_pouch.png
    product_500ml_bottle.png
    product_loose_oil.png
    product_khali.png
    product_mustard_seed_sack.png
```

The app has already registered `assets/images/` in `pubspec.yaml` and references these exact paths from the Owner Dashboard. Until the files are uploaded, image widgets show safe icon fallbacks.

## Generated files

All six assets are 512 × 512 PNGs with an RGBA alpha channel and transparent background:
- `product_5l_jar.png` — 5 litre yellow jar with maroon/gold label panel
- `product_1l_pouch.png` — 1 litre pouch
- `product_500ml_bottle.png` — 500 ml bottle
- `product_loose_oil.png` — open oil bowl / golden oil
- `product_khali.png` — mustard seed cake
- `product_mustard_seed_sack.png` — mustard seeds in jute sack

These are generated design assets, not verified photographs of the approved printed packaging. Replace them with owner-approved product packshots when available.

## After upload

From `apps/banaras_pure_gold/` run:

```bash
flutter pub get
dart format lib test
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --target-platform android-arm64
```
