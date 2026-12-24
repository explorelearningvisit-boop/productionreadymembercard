BAD GYM — Project Context & Task History Log
Updated: 2026-12-24 IST
============================================================

0. CURRENT CONTINUATION SNAPSHOT — 2026-12-24
- User has delegated the BAD GYM dashboard + Studio redesign to engineering
  judgment. Continue in small, reviewable commits; do not ask for another
  setup command. User reports primary account quota is low and wants another
  AI/tool to resume without losing context.
- Read first: `DESIGN.md` (dated 2026-12-24 owner override at top),
  `docs/ECOSYSTEM_REDESIGN_PLAN.md` (stages + acceptance evidence), and
  `docs/studio_audit/TOOL_REGISTRY.md` (control evidence and release history).
- Current branch: `grok/purple-neon-member-dashboard`. b244 / `f13bf78`,
  version `1.0.5+244`, passed GitHub Actions run `51641606824`: format,
  analyzer, full widget tests, ARM64 APK build and signature check. APK SHA-256
  is `32235cfbc0fe804e68aa4a8888b748615997021e8a8b59a4ecd826e6ddd37a0c`;
  release: `https://github.com/explorelearningvisit-boop/productionreadymembercard/releases/tag/latest-qa`.
  Firebase Test Lab skipped for missing credentials; phone install/touch is not
  verified because no ADB target was available and Shizuku was not running.
  Run URL:
  `https://github.com/explorelearningvisit-boop/productionreadymembercard/actions/runs/51641606824`.
- Last focused run of `test/layout_debug_inspector_test.dart` reached at least
  78 passing cases, including owner theme catalog, Training Floor palette,
  matte/glass backdrop branches, image selection, layer order, undo/redo,
  image editing, asset tray, animation and Studio controls. The terminal
  session ended before the final summary was captured; treat the full suite as
  unconfirmed until CI finishes.
- b242 run `51637072970` passed formatting, analyze and widget tests but was
  cancelled during APK build by a later push. b244 needs a fresh full CI run.
- Installer source fix in b241 preserves the existing app when installation is
  rejected and stages via `/data/local/tmp`. Current session had no ADB device;
  `rish` said Shizuku was not running. Physical install/screenshot/touch checks
  are not verified. Never infer the installed app's state from this.
- Current product direction: Training Floor Graphite — graphite equipment
  surfaces, chalk-readable text, one electric-lime active signal, restrained
  component-scoped motion. User-selected themes/assets remain available.
- Workspace in the Android app is at
  `/data/user/0/ai.antigem/files/home/projects/bad-gym`; Ubuntu proot sees it as
  `/data/data/ai.antigem/files/home/projects/bad-gym`. Flutter is available in
  Ubuntu proot; do not install bulky SDKs on phone storage unnecessarily.
- Local `flutter analyze` passed on 2026-12-24. The focused Studio test run
  reached 78 passing cases but its terminal session ended before final summary;
  CI is the authoritative full-suite check. Whole-repo formatter check reports
  18 pre-existing files needing formatting; CI runs formatter before its check.
- Cross-agent continuing log: read `docs/AI_LIVING_CONTEXT.md` and
  `docs/AI_WORK_LOG.md`; after each meaningful request/edit/command/test/CI or
  device state, append with `python3 tool/ai_worklog.py`. This log stores
  actionable summaries, not complete chat transcripts. Separate chat runtimes
  and OS installs cannot be captured automatically; log only verified or
  clearly marked user-reported facts.
- Next actions: ship the cross-agent work logger at the next build number, then
  continue remaining dashboard, toolbar and persistence phases. Maintain the
  audit register as features are checked. Do not claim device QA until a bridge
  is actually available.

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
