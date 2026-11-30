# PulseVault — BAD GYM member dashboard assets

This is the canonical runtime asset directory for the member-card/dashboard UI.

- The original 16 source graphics remain shared Git blobs with the original `assets/member_card/` source directory; four owner-supplied campaign creatives are now registered in PulseVault, with no duplicate binary payload added to Git history.
- Existing WebP artwork remains WebP to preserve transparency and reduce Android bundle size. The Fat Loss support source remains PNG for now.
- UI code and `pubspec.yaml` should reference this directory for new dashboard work.
- Do not bake additional interface text, menu labels, prices, status values or advertiser claims into artwork. The four owner-uploaded campaign creatives may contain baked illustrative copy/QR/member IDs; display them only as clearly labelled PREVIEW artwork, never as live offers or access credentials. Keep app UI text/data in Flutter.
- Advert creatives must be campaign-consistent: image, offer copy and action rotate as one item. Placeholder brands/discounts must be marked as sample until a real campaign is configured.
- The source copy in `assets/member_card/` is intentionally retained as an archive until the runtime migration has passed CI.

## Asset inventory

- `01_member_bodybuilder.webp`
- `03_whey_protein_tub.webp`
- `04_purple_shaker.webp`
- `05_blinkit_grocery_bag.webp`
- `06_creatine_tub.webp`
- `08_gold_profile_badge_panel.webp`
- `10_gold_photo_backplate.webp`
- `15_purple_progress_bar.webp`
- `21_gold_plan_badge_background.webp`
- `22_green_active_badge_background.webp`
- `23_freeze_snowflake_graphic.webp`
- `25_calendar_graphic.webp`
- `27_dumbbell_promo_graphic.webp`
- `28_protinex_tub.webp`
- `29_sbi_payment_card_graphic.webp`
- `fat_loss_support_tub.png`
- `911f33165553cef3f9023193cebed6f8.png` — owner-uploaded berry ice-pop campaign
- `52cb1dac8969e636c0f01aae7fbc8aae.png` — owner-uploaded protein milkshake campaign
- `4b2a51b2e5e9e1743556f01f96041a2e (1).png` — owner-uploaded ice-cream campaign
- `IMG-20260606-WA0006(1).png` — owner-uploaded Legend membership campaign


## Asset originality / quality gate

Before adding/changing art, read docs/ASSET_ORIGINALITY_AND_QUALITY_POLICY.md.

The earlier generated optimized derivative pack was withdrawn: it repeated existing source images in smaller WebP files and did not provide genuinely new artwork. Do not recreate it. Existing originals remain here and may be used directly where appropriate.

New detailed artwork must be unique against the whole repository. Target an 8K-quality master (7,680px long edge); record actual native dimensions and any genuine super-resolution method. Verify real alpha, subject bounds, 5–8% transparent margin, silhouette and edge quality at 100% over pearl and emerald backgrounds. Keep approved master and separately downsampled 3× runtime derivative, recording parent SHA-256. Cropping, recoloring, resizing or WebP conversion of existing source art is never described as new or unique artwork.


## Member Rewards banner extraction — owner reference 2026-11-30
- Runtime asset filename: member_rewards_banner.webp.
- Source: second/final dashboard reference 1000323408.png; crop rectangle (20, 726)–(901, 889) in source pixels.
- Native extracted crop: 881×163 px; source screenshot SHA-256 5422dab59912b8dcad21fa21782f457da6f5c1409ee9eb921d6a46502612cc95.
- This is a technical crop of owner-supplied promotional artwork, not newly generated artwork. The baked “250 Points” is sample banner copy; the preview explicitly says no points balance or redemption service is connected.
- The source screenshot does not contain recoverable 8K detail. Do not label this crop/upscale as 8K. The extracted 881px width is already approximately 2.45× a 360dp mobile content width; preserve native crop resolution.
- Keep the banner at its 881:163 aspect ratio; do not overlay UI text on the baked composition.


## Recovered original PulseVault source pack

The 14 numbered original PNG cutouts/reference assets have been restored from `reference_library/recovered_from_history/assets/material_pack/inbox/PulseVault/` into this folder. They reuse the original Git blobs without re-encoding or recompression. The recovered `09_member_dashboard_reference.png` is a design reference only, not a runtime background. Keep source artwork unchanged and consult `manifest.json` for blob hashes and file sizes.
