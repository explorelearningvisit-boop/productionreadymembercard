# PulseVault — BAD GYM Dashboard Assets

This is the active, owner-supplied source-art folder for the BAD GYM member dashboard.

- Use `ASSET_CATALOG.md` for the semantic filename and visual role of every image.
- Use `manifest.json` for original Git blob SHA, provenance, dimensions and transparency metadata.
- Naming uses ordered descriptive filenames for source packs and descriptive slugs for campaigns/features.
- All owner artwork is preserved byte-for-byte. Opaque hash/WhatsApp export filenames were replaced by descriptive paths without changing the underlying Git blobs.
- The duplicate `fat_loss_support_tub.png` path was removed because it was byte-identical to `04_fat_loss_support_tub_cutout.png`; the original binary remains.
- `member_rewards_foreground_art.png` is a transparent 881×163 foreground asset. Flutter composes the Pink + Pearl background and text natively; its baked 250 Points copy is illustrative only.
- `09_member_dashboard_reference.png` is design guidance only, never a flattened runtime background.

Before adding or changing artwork, follow `docs/ASSET_ORIGINALITY_AND_QUALITY_POLICY.md`. Never crop, recolor, resize, re-encode or overwrite original source art without an explicit, documented approval.
