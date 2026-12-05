# BAD GYM asset duplicate audit — 2026-12-05

## Result

The uploaded `23:13` individual-asset group was inspected one-by-one. All 34
files are byte-for-byte matches for existing files in
`assets/material_pack/inbox/PulseVault/`. Their opaque upload names are not new
artwork and must not be copied into the runtime or re-encoded as a second pack.

The two later standalone uploads are also duplicates:

- `d953f356...webp` → `03_whey_protein_tub.webp`
- `c6c0c0a4...webp` → `05_blinkit_grocery_bag.webp`

The uploaded contact sheets and dashboard screenshots are references only. They
are not runtime artwork.

## Exact mappings

| Uploaded file | Canonical runtime file |
|---|---|
| `01ba8f15...png` | `11_sbi_payment_card_cutout.png` |
| `038e6c3f...png` | `whey_chocolate_tub_cutout.png` |
| `04b169c6...png` | `02_whey_protein_bundle_cutout.png` |
| `05b1a946...png` | `08_purple_shaker_bottle_cutout.png` |
| `15998437...png` | `payment_ruby_shaker_banner_shell.png` |
| `1c181330...png` | `06_whey_recovery_tub_cutout.png` |
| `259beb45...png` | `04_fat_loss_support_tub_cutout.png` |
| `25eab20b...webp` | `28_protinex_tub.webp` |
| `36e0df2d...webp` | `04_purple_shaker.webp` |
| `3c6c81af...png` | `whey_gold_emerald_banner_shell.png` |
| `42b3fae1...png` | `emerald_split_activity_shell.png` |
| `441aca6b...png` | `spark_emerald_pass_tag_shell.png` |
| `4e6901ae...png` | `portrait_gold_plate_v2.png` |
| `5d788593...png` | `pink_payment_due_shell.png` |
| `605e2aff...png` | `oziva_fat_loss_cutout_v2.png` |
| `618f6560...png` | `07_creatine_monohydrate_tub_cutout.png` |
| `641704ba...webp` | `29_sbi_payment_card_graphic.webp` |
| `6dc21fbc...png` | `kpi_creatine_glass_card.png` |
| `72151f33...png` | `dumbbell_3d_cutout.png` |
| `814d5303...png` | `top_emerald_activity_shell.png` |
| `891ae588...png` | `emerald_creatine_offer_shell.png` |
| `9877c495...png` | `mb_whey_leaves_cutout.png` |
| `9c70ab49...png` | `ashwani_hero_cutout.png` |
| `b0c8c67a...png` | `01_whey_protein_tub_cutout.png` |
| `b6b910cf...png` | `kpi_payment_glass_card.png` |
| `b7086d16...png` | `mb_creatine_dumbbell_cutout.png` |
| `b7e7fa1d...png` | `whey_promo_banner_shell.png` |
| `b824d59c...png` | `gym_athletes_squad_cutout.png` |
| `c9ff1407...png` | `sbi_card_glow_cutout.png` |
| `ccbdd755...png` | `creatine_black_tub_cutout.png` |
| `db7c9611...webp` | `06_creatine_tub.webp` |
| `e4602b0d...png` | `kpi_whey_glass_card.png` |
| `ec643511...png` | `muscleblaze_creatine_tub_cutout.png` |
| `f911d1bf...png` | `kpi_body_glass_card.png` |

The SHA-256 values used for the comparison are recorded in the source audit
run; canonical hashes and alpha metadata remain in
`assets/material_pack/inbox/PulseVault/manifest.json`.

The reproducible checker is:

```bash
python3 tool/audit_pulsevault_assets.py \
  --canonical assets/material_pack/inbox/PulseVault \
  --uploads /path/to/uploaded-files
```

## Runtime decision

No duplicate binaries, crops, recolors, resizes or format conversions were
created. The active app references the canonical PulseVault paths directly.
Transparent PNGs are used where the source is PNG; approved transparent WebP
files remain WebP because Flutter supports their real alpha and converting them
would only create a duplicate derivative.
