# Owner Reference Asset Pack

The latest uploaded cutouts and visual surfaces are bundled directly into the Studio's **Assets Pack & Gallery**. Each owner reference also has a one-tap dashboard theme. Selecting that theme applies its canvas language, palette, typography mood, surface/border treatment, and motion preset. Transparent companions are applied to portrait art only when a verified cutout exists; experimental variants stay explicitly labelled in the gallery.

All 55 image files currently available in the workspace attachment batch are also preserved under `assets/material_pack/inbox/PulseVault/owner_reference_batch/`. The tray loader explicitly includes that nested folder, so the batch remains searchable instead of being silently dropped.

## Processed asset registry

`tools/prepare_owner_reference_assets.py --aggressive` generated `owner_reference_batch/processed/manifest.json` for all 55 sources. The audit found 9 true-alpha PNG sources and 46 opaque JPG/editorial/background references. The 9 alpha sources are tight-cropped into `processed/*_cutout.png`; every opaque source also has a reversible `*_experimental_cutout.png` variant. Originals remain canonical backgrounds/textures. Experimental variants are marked review-required and are never silently promoted to the theme foreground. Every record includes its theme ID, asset role, motion hint, and both source/processed paths.

This distinction is intentional: a background image cannot honestly be called a verified transparent cutout. Studio can still use all 55 images as full visual-language themes, while verified and experimental cutouts are separately labelled and selectable in the horizontal/vertical gallery.

| Asset | Intended use |
| --- | --- |
| `owner_ref_juiceplug_basket.png` | green wellness/product hero, transparent cutout |
| `owner_ref_smoothie_labels.jpg` | orange/olive/strawberry product-panel language |
| `owner_ref_neon_panel.jpg` | dark neon background texture and rim-light reference |
| `owner_ref_red_satin_ad.jpg` | premium red/black satin campaign backdrop |
| `owner_ref_watermelon_editorial.png` | red editorial campaign cutout |
| `owner_ref_harley_character.png` | comic/hero character cutout |
| `owner_ref_anime_stretch.png` | purple fitness/stretch illustration |
| `owner_ref_duo_fitness_cutout.png` | two-person fitness campaign art |
| `owner_ref_red_lingerie_cutout.png` | red satin/lace material reference; optional campaign art |
| `owner_ref_red_bikini_cutout.png` | red fitness/swim campaign cutout |

The asset tray keeps these independent from the theme system: theme controls remain responsible for font, text color, canvas/background, card color, radius, border, glass/rim, glow, curve, grid and gloss. This separation prevents an asset drop from unexpectedly changing the whole dashboard language.
