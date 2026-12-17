BAD GYM — Project Context & Task History Log
Updated: 2026-12-08 12:25 IST
============================================================

1. SHARED PROJECT & ASSET LOCATIONS
- Local Code Repo: /data/user/0/ai.antigem/files/home/projects/bad-gym
- GitHub Repo: https://github.com/explorelearningvisit-boop/productionreadymembercard
- Active Branch: grok/purple-neon-member-dashboard
- Phone Asset Hub: /sdcard/Download/BADGYM_ASSETS_INBOX/
  - drop_here/: user raw asset inbox
  - from_chat/: all user-uploaded screenshots & 3D assets
  - from_github_assets/: mirror of repository assets/
- Runtime Assets: assets/material_pack/inbox/PulseVault/ (registered in pubspec.yaml & manifest.json)

2. CHRONOLOGICAL BUILD & TASK HISTORY
- 2026-12-07 00:19 IST | b10 (1.0.5+10, b811e0c)
  - Fixed Emerald+Pearl pixel fidelity, trimmed white margins from CHECK-IN & FREEZE into clean RGBA PNGs, fixed bell beside name, fixed storefront Whey banner & Current picks peek.
- 2026-12-07 01:40 IST | b11 (1.0.5+11, ea30af0)
  - Integrated UPI 10% Cashback split payment banner with upi_phone_coins_cutout.png.
- 2026-12-07 19:21 IST | b12 (1.0.5+12, 585ca3a)
  - Added 7 user-uploaded 3D RGBA cutouts into PulseVault & manifest.json.
- 2026-12-07 22:16 IST | b14 (1.0.5+14, 3257fc7) & b15 (1.0.5+15, ad36823)
  - Kept 3D pop-out on top cards/banners; removed duplicate athlete/tub overlays & muddy rail background.
- 2026-12-08 10:06 IST | b17 (DeepSeek, 65e7724)
  - DeepSeek switched dashboard to dark Neon Iron charcoal theme.
- 2026-12-08 10:40 IST | b18 (1.0.5+18, 6f8d776)
  - Reverted dark charcoal theme back to bright Emerald+Pearl, slimmed vertical rail (48-56dp), enlarged storefront Whey art.
- 2026-12-08 11:14 IST | b19 (1.0.5+19, 530a0b3)
  - Increased CHECK-IN/FREEZE vertical share, enlarged SPARK PASS, added 2s rotating offers (UPI 10%, Whey 25%, Creatine 15%, Fat Loss 20%) in Payment banner.
- 2026-12-08 12:25 IST | b20 (1.0.5+20)
  - Switched CHECK-IN & FREEZE to BoxFit.fill to fill full height/width without white gaps; removed Clip.antiAlias blocking on Payment 3D pop-out; added Mini Ad Slot (20% Shaker) at bottom of Vertical Rail.

3. PERMANENT RULES IN MEMORY
- Communicate concisely in Hindi (Devanagari script).
- Increment progressive build number (+19 -> +20 -> +21) in pubspec.yaml on every GitHub build.
- Single Common Phone APK Folder: `/sdcard/Download/BADGYM_APP/bad-gym-latest.apk` (with `.sha256` & `BUILD_INFO.txt`). Any AI MUST auto-create `/sdcard/Download/BADGYM_APP/` (`mkdir -p`) if deleted, purge stale APKs/backups/temp files first via `bash tool/clean_install_apk.sh`, and never place the latest APK in another folder.
