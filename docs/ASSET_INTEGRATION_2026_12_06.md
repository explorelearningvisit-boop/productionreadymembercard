# BAD GYM owner asset integration — 2026-12-06

## Scope

Ten owner-supplied graphics uploaded on 2026-12-06 were reviewed one-by-one and
integrated into the Emerald + Pearl dashboard. None is a byte duplicate of an
existing PulseVault file. The nine opaque sources are copied byte-for-byte under
semantic runtime names; no crop, resize, re-encode or recolour was made for
them. One technical alpha derivative exists and is labelled as such.

Source pack: `assets/material_pack/inbox/PulseVault/source_2026_12_06/`.
Runtime files: `assets/material_pack/inbox/PulseVault/`.
Machine-readable provenance: `assets/material_pack/inbox/PulseVault/manifest.json`
(`ownerUploads20261206` plus per-file `sha256`, dimensions, alpha and slot).

## Integration map

| Runtime file | Source | Dimensions | Alpha | Slot / treatment |
|---|---|---|---|---|
| `checkin_emerald_biometric_shell.jpg` | `1000325066_checkin_shell.jpg` | 2000×691 | No | Routine dashboard check-in card, `BoxFit.cover`; native title, time and status remain Flutter text over a soft shadow. Alert states keep the native red card, icon and ECG. |
| `freeze_ice_mountain_shell.jpg` | `1000325065_freeze_shell_a.jpg` | 2000×646 | No | Routine dashboard freeze card, `BoxFit.cover`; native freeze copy stays on the left. Alert states keep the native pale-red card. |
| `freeze_ice_mountain_shell_alt.jpg` | `1000325064_freeze_shell_b.jpg` | 2000×646 | No | Freeze request preview sheet hero, `BoxFit.cover` at 3.05:1. |
| `whey_athlete_emerald_banner.jpg` | `1000325060_whey_banner.jpg` | 2000×667 | No | Whey campaign preview hero. Sponsor copy and CTA remain native and Demo-labelled. |
| `spark_pass_tag_hero.jpg` | `1000325062_pass_tag.jpg` | 1086×1448 | No (black field) | Member Pass sheet art hero. The master stays untouched; the runtime uses the pre-composited `spark_pass_tag_emerald_plate.png` (540×720) on the deep-emerald plate so no black rectangle appears. Native name/plan/ID stay editable. |
| `intelligence_ecg_glass_shell.jpg` | `1000324289_intelligence_shell_ecg.jpg` | 2000×575 | No | Gym intelligence campaign preview hero. |
| `blinkit_attend_badge_owner.png` | `1000324300_blinkit_badge.png` | 236×361 | Yes, full-frame alpha | Attendance partner card badge and campaign preview. |
| `zomato_swiggy_partner_badge_owner.png` | `1000324294_zomato_badge.jpg` | 250×298 | Yes, derivative | Zomato campaign preview badge. |
| `zomato_healthy_meals_wide.jpg` | `1000324286_zomato_banner.jpg` | 2000×255 | No | Zomato campaign preview hero with baked offer copy; explictly an opaque owner composition. |
| `exclusive_offers_purple_shell.jpg` | `1000323985_exclusive_shell.jpg` | 2000×604 | No | Exclusive MuscleBlaze offer preview hero. Purple is confined to this sponsor surface. |

## Alpha and background findings

- Only `1000324300_blinkit_badge.png` shipped with a true alpha channel.
- `1000324294_zomato_badge.jpg` is an opaque JPEG with a black field. A
  border-connected black flood fill, 1 px edge erosion and 0.4 px feather were
  used to create `zomato_swiggy_partner_badge_owner.png`. Parent SHA-256:
  `0892b5ea876b3d7a83cafb53c4f4accd661eb1e9a20f8449dc9a8c8f0d601890`.
  The derivative was composited over pearl, emerald and white before use; it is
  a technical derivative, not new artwork.
- `spark_pass_tag_hero.jpg` keeps its black field. The first implementation
  relied on a runtime `ColorFiltered(BlendMode.lighten)` over the deep-emerald
  `#062E18` plate. On the release APK (Mali GPU) that saveLayer flooded the
  entire modal surface with the plate colour, hiding the sheet background and
  the hero text. The plate is now baked into
  `spark_pass_tag_emerald_plate.png` (540×720, Lanczos downsample then
  per-channel `max` against `#062E18`), and the sheet paints it as a plain
  image. Parent SHA-256:
  `4be3633d8292365a0a266da2f6dd5893f431943f1688237cb234e41ce715f3f0`;
  derivative SHA-256:
  `39fb68eb6506dcb0fde0622ba8e2d55a5c3663cafc312eea13dfe12bc9ea495c`.
  This is a technical derivative, not new artwork, and no alpha file was
  fabricated.
- All other uploads are opaque JPEGs. They are clipped with rounded corners and
  used as wide art plates; no claim of transparency is made.

## Native UI retained

Every label, icon, counter, timestamp, offer string, CTA, badge and hit area
that carried meaning before the integration is still native Flutter. The new
art supplies depth and brand texture only. The check-in ECG regression was
adapted to the art-shell state: the art carries the decorative ECG, while the
native timestamp keeps a stable key and must remain in the upper card band. In
alert states the native ECG painter is still rendered and still sits below the
timestamp.

## Owner-requested top-only composite — 2026-12-06

- `gym_intelligence_top_activity_shell_blank.png` is used as a unified
  Check-in/Freeze shell only at usable dashboard heights of 720dp and above.
- Its finished reference counterpart contains fixed sample dates and a paused
  plan label, so that baked-copy variant is not used. Runtime brand text,
  notification count, check-in/freeze values and both tap targets remain live
  Flutter UI.
- Compact layouts and P0/P1 alert overrides keep the existing Emerald/alert
  cards. The rest of the dashboard is unchanged.
- Physical QA capture:
  `/data/user/0/ai.antigem/files/usr/tmp/opencode/top-composite-a796f0c.png`.

## Responsive, motion and accessibility notes

- Check-in/freeze art shells use the existing 40–52 dp responsive strip; the
  source aspect is cropped vertically, and all text is inside `FittedBox`
  bounds.
- Campaign heroes use `AspectRatio` (`3.05:1` default, `7.4:1` for the wide
  Zomato banner) inside `ClipRRect`.
- Art is behind `IgnorePointer`; taps still go to the original native cards.
- Reduced motion uses the existing `disableAnimations` paths unchanged.
- Partner badges are bounded to the card height, so 320 dp and compact layouts
  cannot overflow.

## Verification limits

Local Flutter tooling is unavailable in this workspace, so validation is
performed by GitHub Actions. The owner's 2026-12-03 reference images are not in
the repository; no pixel-perfect comparison is claimed. Device screenshots of
the CI APK remain the visual evidence.
