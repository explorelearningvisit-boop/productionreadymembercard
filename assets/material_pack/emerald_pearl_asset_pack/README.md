# Emerald + Pearl asset pack index

This folder is the canonical, ratio-safe asset-pack index for the BAD GYM
dashboard. It intentionally contains no copied binaries.

All runtime artwork lives once, under
`../inbox/PulseVault/`. Use the paths in `manifest.json` directly from Flutter.
The uploaded opaque/hash-named files were audited and found to be exact
duplicates; copying or converting them would violate the asset originality
policy and inflate the APK.

## Format policy

- Native Flutter owns labels, numbers, icons, controls and chart geometry.
- Isolated art uses `BoxFit.contain` and keeps the source aspect ratio.
- Transparent PNG shells are used only as bounded decorative surfaces.
- Transparent WebP sources remain WebP when they already pass alpha QA.
- Full screenshots and contact sheets are design references, never runtime
  backgrounds.
- Sponsor artwork remains paired with its advertiser and is labelled Preview or
  Demo until a service verifies it.

## Canonical source

See `manifest.json` for the Emerald + Pearl slots and the exact canonical
PulseVault file used by each component.

