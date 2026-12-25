# BAD GYM Studio audit and design memory

This folder is the project-side index for the phone's live Studio design and the tools that edit it.

## Source of truth

The installed app writes the current design memory to:

`/sdcard/Download/BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY/`

- `LATEST_DESIGN_SPEC.json` is the complete editable state, including element overrides, measured sizes, layer visibility, image paths and motion values.
- `DESIGN_CHANGELOG.txt` is the human-readable summary.
- `assets/` contains standalone copies of active uploaded images, with element and role in each filename.

A read-only snapshot from 2026-12-22 is kept in `phone_snapshots/2026-12-22/`. The image files themselves remain in the phone vault; the JSON paths point to app-private files and are only resolvable on that phone. Future audits should read the two live files above, compare them with the prior snapshot, then add a dated snapshot here. Never treat an exported toolbar option as proof it works: see the control matrix.

## Current map

- [`TOOL_REGISTRY.md`](TOOL_REGISTRY.md): toolbar and editor entry points, handlers, tests, status and current findings.
- [`MOTION_REGISTRY.json`](MOTION_REGISTRY.json): available animation presets and the active preset assignments in the phone snapshot.
- [`phone_snapshots/2026-12-22/LATEST_DESIGN_SPEC.json`](phone_snapshots/2026-12-22/LATEST_DESIGN_SPEC.json): exact owner-authored spec snapshot.
- [`phone_snapshots/2026-12-22/DESIGN_CHANGELOG.txt`](phone_snapshots/2026-12-22/DESIGN_CHANGELOG.txt): exact phone changelog snapshot.

## Audit labels

- **Automated pass**: a targeted Flutter test asserts the behavior.
- **Source wired**: a visible control reaches an implementation, but no focused behavior assertion was found.
- **Device pending**: requires a real Android touch/picker/permission/render check. This environment currently has no connected ADB device or running Shizuku bridge.
- **Fixed in b205 / verified in b206**: exact measured image bounds win over a neighbor's expanded artwork hit area; regression test and full CI passed.
- **Fixed and verified in b207**: a selected front image, background image or extra image layer receives its own drag, pinch scale and resize-handle gestures instead of changing the host component geometry. Full CI passed.

The latest release's full Flutter CI passed on 2026-12-23. Real Android touch feel, gallery/system picker permissions, app install confirmation and two-device collaboration remain pending because this session has no connected device bridge. Do not label those paths physically verified based on widget tests.
