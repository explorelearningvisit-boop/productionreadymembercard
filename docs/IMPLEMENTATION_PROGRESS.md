# BAD GYM — Wine + Pearl implementation progress

Updated: 2026-11-30  
Branch: grok/purple-neon-member-dashboard

## Owner reference and campaign integration — 2026-11-30

- New owner-uploaded dashboard screenshot (864×1536px) is the visual reference for the Wine + Pearl shell, brand header, typography hierarchy and section composition. The screenshot is not a runtime asset.
- Updated the shared plan shell and rail to wine-burgundy and warm pearl; preserved semantic emerald success/progress, champagne Gold Plan, mint Attendance/Body, lavender Workout, ice Freeze/Payment, rose due/absence, amber late and muted-violet holiday.
- Added a compact BAD GYM brand header with menu, notification preview and member-profile action.
- Registered four existing owner-uploaded PulseVault campaign files in pubspec and manifest. No binary artwork was regenerated, cropped, recolored, re-encoded or duplicated.
- Wired Protein Milkshake, Berry Ice Pop, Ice Cream and Legend Membership creatives into existing PREVIEW campaign placements. Embedded QR/member IDs and baked prices remain illustrative and are explicitly not valid credentials or verified offers.
- Existing member values and Activity/Event domain are unchanged.
- Updated campaign preview assertions and registered all four PNG assets.
- Code commits: `dcb03b5cec3ce50b95697f8c274601a863f3957f` and `370b3dfefffd9fcd4f0158c5c12211090d0122eb`.
- **CI verified — Build #837:** commit `6d3c9754f0206ed0da677b51aa96693c8783f2c8` passed dependency resolution, PulseVault audit, Dart formatting, `flutter analyze`, all **39 Flutter tests** (including the owner-reference 360×640 viewport), ARM64 release build, APK signature verification and artifact upload. [Workflow run](https://github.com/explorelearningvisit-boop/productionreadymembercard/actions/runs/46297017353).
- **QA APK:** `bad-gym-member-card-arm64-release`, 26,172,900 bytes (about 25 MiB), SHA-256 `68fe511c78e1a1aff4a40248b9b10a018adb9b51c5134154cfb67990fb6b66fc`. APK signature v2 verified. This CI artifact is signed with the Android Debug certificate, so it is a QA/install-test build, not a Play Store production-signed build.
- **PulseVault audit:** 20 manifest entries, 20 files audited, 0 missing. All four uploaded campaign PNGs are RGBA true-alpha. Three art files touch a canvas edge; keep `BoxFit.contain` and inspect final slot framing during device QA. The audit report is available as the `bad-gym-pulsevault-asset-audit` workflow artifact.
- **Still outstanding:** physical Xiaomi 11i install/capture, aligned screenshot overlay/diff and frame-pacing measurement. Firebase Test Lab did not run because GCP/Firebase credentials are not configured. Do not claim 100% pixel parity or physical-device certification.

## Previous verified baseline

- Latest verified code/test commit before this batch: `8d828f3551dc6358c0a41392bc13036e244cc634`.
- Build #797 passed formatting, analyzer, 28 widget tests, Android ARM64 release QA APK, v2 signature and artifact upload.
- Build #832 on asset-upload commit `027db61ed8b3463cc0fc61b6e31119929148db3a` succeeded. It verified asset upload only, not the code changes described above.
- See `docs/CHAT_HANDOFF.md` for the prior APK/device validation boundary.

# BAD GYM — Emerald Pearl implementation progress

Updated: 2026-11-29  
Branch: grok/purple-neon-member-dashboard  
Resume rule: verify current HEAD and latest CI before trusting this ledger.

## Current verified status — 2026-11-29

- Latest verified code/test head: `8d828f3551dc6358c0a41392bc13036e244cc634` — compact Freeze header overflow fix plus assertion that both compact Protinex sponsor placements render.
- GitHub Actions Build **#797 SUCCESS**: https://github.com/explorelearningvisit-boop/productionreadymembercard/actions/runs/46178109069
- Passed: PulseVault dimension/transparency audit, source archive, Dart format verification, Flutter analyzer, all **28 widget tests**, optimized Android ARM64 release QA APK build, APK v2 signature verification and artifact upload.
- QA APK: 19.1 MB; SHA-256 `4e6a45584c96845ffd57f97605b1950b7fdf9e0cbae1d5810b11859b916b0c8c`.
- Artifact: `bad-gym-member-card-arm64-release`, ID `15276098402`; download page: https://github.com/explorelearningvisit-boop/productionreadymembercard/actions/runs/46178109069/artifacts/15276098402; expires 2026-12-12 18:54:49 UTC.
- Signature is valid under APK Signature Scheme v2. Signer certificate is **Android Debug**; this is an installable QA build, not a private-keystore/Play production release.
- Firebase Test Lab and Firebase App Distribution were skipped because their Google/Firebase credentials are not configured.
- **Still pending:** install/launch and interaction on the physical Xiaomi 11i; capture Attendance, Workout, Payment and Body at 360dp; align/overlay/diff against the approved owner reference; profile frame pacing on physical hardware. CI success does not certify these.
- Next action: use the artifact above for physical QA, record model/OS/API/viewport and screenshots, then repair only measured visual/interaction differences. Do not generate or duplicate art without a documented visual gap.



## Approved visual and behavior
- Emerald + Pearl master remains current; specification in docs/BADGYM_EMERALD_PEARL_VISUAL_MASTER_SPEC_2026-11-28.md.
- Four KPI states: Attendance, Workout, Payment, Body; one dashboard and four contextual lower-panel views.
- Main app cycles through the four KPI states every 3 seconds. A thin line below the KPI row fills from zero to full; no countdown number.
- Center arrow toggles the lower workspace: ON shows contextual rail/details; OFF removes the entire lower workspace without a quick-summary placeholder.
- Manual KPI taps remain enabled. Reduced-motion or non-resumed lifecycle pauses the timer.
- Compact row budgets reclaim about 20dp net on the 360dp target while retaining labels/values.
- Sponsored product artwork uses finite entrance motion; no perpetual animation.

## Previous verified checkpoints
- Stage 1 Emerald/Pearl theme verified by Build #720 on c23eb0a779d00e973d76e6838341e93ceb0952d0.
- Original PulseVault metadata audit Build #722 (16/16 files) and source-image review Build #723 completed.
- Earlier report: docs/PULSEVAULT_ASSET_AUDIT_2026-11-28.md.
- Live Git tree inspection confirmed PulseVault/optimized does not exist. The derivative generator was not delivering unique creative art and is withdrawn.

## Current change batch
- Timer + centered details toggle + quick snapshot mode: commit ba8d4c7e36902d5f3f7447046fd942d15b718cde.
- Campaign asset path migration, finite ad-art entrances, increased image slots, native fallback for cropped dumbbell campaign, and new widget tests: commit ef65e9ed67ab4c8c4492052c16ea4d0615458348.
- Owner quality rule is mandatory in AGENTS.md and docs/ASSET_ORIGINALITY_AND_QUALITY_POLICY.md: no duplicates, no fake 8K, unique concept first, true transparency/edge checks and provenance.
- Previous generator made low-value copies of existing artwork; its script and auto-commit workflow are being removed. No optimized/ binary files were present in the live Git tree despite earlier claims.

## Validation state
- Latest verified app CI before the current owner-requested changes: **Build #751 SUCCESS** on commit `905d887a669b7864b243fd34e6624de395a120a6`.
- Build #751 passed: PulseVault dimensions/transparency audit, source asset archive, Dart format, Flutter analyzer, widget tests, optimized ARM64 release APK build, APK v2 signature verification and artifact upload.
- The initial test failures were corrected in focused commits: analyzer import fixes (`413ab34`), const lint (`0247c95`), narrow KPI ad footer width (`fa24060`, `e41b583`), compact header breakpoint and Freeze/member identity height budgets (`e48618b`), conditional Text const (`f413dc9`). No tests were disabled or weakened.
- Build #751 APK: 18.9MB; SHA-256 `32295699d63e57ad3037f47fcbb98b44847d0cbfde250f16bd28bb9c83ec1289`; ARM64 APK v2 signature verification passed.
- GitHub artifact: `bad-gym-member-card-arm64-release`, artifact ID `15270102597`; run https://github.com/explorelearningvisit-boop/productionreadymembercard/actions/runs/46161803942.
- Firebase Test Lab/App Distribution skipped because required Google/Firebase credentials are not configured.
- Physical Xiaomi device install/launch and actual reference screenshot overlay/diff remain pending. CI/widget viewport tests are not device or pixel-perfect certification.
- No new unique art generated. The owner’s originality/8K/real-alpha policy remains mandatory; the old duplicate derivative generator is withdrawn.

## Next action
1. Verify the latest CI run for the current toggle/visual commits; Build #751 is only the pre-change baseline.
2. Review original PulseVault assets and their suitability; do not create derivative packs or generate artwork without a documented visual gap.
3. After CI passes, render 320/360/390dp and perform reference overlay/diff.
4. Record exact commit/run results here and in docs/CHAT_HANDOFF.md.

- 2026-11-28: Owner mandated unique artwork only, 8K-quality master targets, true transparency/edge verification and no repetitive low-quality WebP duplicates. Durable rule stored in AGENTS.md and docs/ASSET_ORIGINALITY_AND_QUALITY_POLICY.md.
- 2026-11-28: Live Git tree had no optimized binaries; earlier statement that these were uploaded was inaccurate. Duplicate derivative workflow withdrawn.


## Latest successful checkpoint before current owner changes — Build #751
- Baseline code commit: `905d887a669b7864b243fd34e6624de395a120a6`.
- GitHub Actions: Build #751 SUCCESS — https://github.com/explorelearningvisit-boop/productionreadymembercard/actions/runs/46161803942
- Passed: PulseVault dimensions/transparency audit, source archive, formatting, analyzer, widget tests, ARM64 release build, APK v2 signature verification and artifact upload.
- APK artifact ID: 15270102597 (`bad-gym-member-card-arm64-release`); APK size 18.9MB; SHA-256 `32295699d63e57ad3037f47fcbb98b44847d0cbfde250f16bd28bb9c83ec1289`.
- Firebase Test Lab was skipped because credentials were not configured. Physical-device validation and aligned screenshot diff remain pending.
- This is the last verified baseline only. The later toggle and Emerald facet/Freeze refinements are not covered by Build #751.


## Visual comparison repair — owner screenshots, 2026-11-28

Compared the current Payment-module capture with the supplied full-dashboard reference and traced differences to source, not just appearance.

### Findings and repairs committed
- SafeArea height was compared directly against 800dp, so normal 360×800-class devices were incorrectly forced into the compact top-stack budgets. Breakpoint is now 704dp usable height; the full reference stack uses the approved 58 / 100 / 62 / 52 / 130dp row budgets.
- Context rail was 62dp at 360dp width. It now targets 54dp at 360dp, with 50dp and 56dp responsive neighbours.
- Membership progress used a hard-coded purple gradient. It now uses the Emerald semantic gradient.
- Freeze header loaded purple shaker and snowflake assets. Both references were retired from runtime code in favour of native ice/drink icons; the old source images remain in PulseVault but were removed from pubspec bundling.
- Workout campaign was saturated purple. It now uses the muted lavender surface and restrained semantic accent.
- Unverified offer actions used purchase/shop language. Campaign actions now open preview only; Freeze and Recovery creative explicitly identify themselves as Demo.
- Payment detail page top-aligned a short set of cards, leaving a large unused lower region. Shared page layout now distributes sections through the available panel height; the clipped balance note was shortened.
- Added regression tests for 360dp full-height KPI/rail geometry, native Freeze icons, Demo copy and campaign preview semantics.

### Skills reviewed and applied
- Unslop: all nine audit passes (spacing, color, icons, copy, type, layout, details, visuals, motion); visual direction remains the owner-approved Emerald + Pearl. Credit: Damir Sokolovsky, Unslop, CC BY 4.0.
- Animmaster Lib: native Flutter transitions only; existing finite transitions and reduced-motion handling retained. No paid source or web runtime copied.
- Skiper UI: native Flutter card/status interaction principles only; no React registry component or npm dependency copied.
- Vengeance UI: native press/focus interaction principles only; no external source copied, so no MIT source file was imported.

### Commits in this repair batch
- `3c57a51` — safe-area layout, rail and purple art cleanup
- `43d3b01` — campaign palette and preview CTA
- `b854bd6` — detail-panel vertical distribution
- `786cfa3` — viewport and campaign regression tests
- `1113430` — muted lavender contrast and preview-only campaign actions
- `903640c` — stop bundling retired purple assets
- `0126142` — shorter payment balance note
- `4160acdb` — campaign semantics test update
- `75588d0` / `2777aea` — smooth usable-height interpolation for header, KPI rows and portrait
- `7a8656c` — progressive 680/700/720dp layout regression test

### Asset and validation status
- No existing PulseVault artwork was duplicated, recolored, cropped or re-encoded; no new art was generated.
- The owner-provided green shaker inspected in chat is 487×513 RGBA PNG with true alpha. Its visible bbox is (140, 2, 354, 485), so top transparent breathing margin is only 2px. It still needs a separately approved, 5–8%-padded 3× runtime derivative and parent-SHA manifest entry before it can replace the native icon. It has **not** been committed to the repository.
- Previous Build #733 is not evidence for this repair batch. A fresh push-triggered CI run must pass format, analyzer, widget tests, ARM64 build and signature checks before a new APK is called verified.
- Real Xiaomi 11i capture, screenshot overlay/diff and physical-device validation remain pending. Do not claim pixel-perfect certification.

## Owner toggle collapse correction — 2026-11-28
- The details toggle now conditionally removes the entire lower detailed workspace when OFF. It no longer swaps in a full-height Quick view card, so the lower workspace rail, panel surface and panel border are absent in compact mode.
- The obsolete _quickSummary placeholder was removed from member_dashboard_screen.dart.
- Updated the widget regression test to assert that OFF mode has no navigation rail, no Quick view, no Attendance Analytics panel, and that ON restores the detailed workspace.
- Commits: screen behavior 4a921f42957f710ee0ecded9fc1a9cbcaf93e185; test f05bfd4a24a667e610d38eb2b67f638127818082; obsolete widget removal 7d7af37c5a90b62f708309db163f26049d545ded.
- CI for these commits has not yet been verified. Do not distribute a new APK or claim the toggle repair is build-verified until the branch workflow passes.
- Scope boundary: the other app components mentioned by the owner are on another branch and were not merged or edited. The current branch's MemberDashboardScreen is a full-screen Scaffold; exposing another branch's content below the collapsed dashboard requires a parent-shell integration when that branch is intentionally brought together. Do not invent substitute content here.

## Reference visual refinement — 2026-11-28
- Replaced the member portrait's Gold badge backplate with a dedicated Emerald gradient and crisp native geometric facets behind the existing transparent PulseVault bodybuilder cut-out.
- Changed Freeze surface to an ice-white / pale-blue glass gradient; Check-in and Freeze headings now use a stronger 700 weight; selected rail icon/text use Emerald ink rather than brown.
- Existing member/product artwork remains the source of truth. No duplicate/cropped/recolored raster art or fake 8K output was generated. Decorative facets, iconography and text remain native Flutter so they stay crisp, editable and lightweight.
- Visual commit: 9a6382664fc77983298fd57e706e4c5f98e58d9b. CI, actual-device capture and screenshot overlay are pending.

## Layered campaign and KPI surfaces — 2026-11-28
- Added native CustomPainter facets behind the existing Check-in bodybuilder cut-out and a restrained liquid-glass wave behind the existing whey product art.
- KPI tiles now use a subtle semantic tint-to-pearl gradient. The Freeze panel remains an ice-white/pale-blue gradient; member portrait backplate remains Emerald with native facets.
- Top Whey demo CTA is PREVIEW, not BUY NOW, because no verified purchase destination is configured. Existing PulseVault cut-outs are reused; no new raster assets were generated because the effects are lightweight native Flutter layers and existing artwork already fills the product slots.
- Commits: check-in/whey native layers 61f86dff2c814ac30bf2f43206f2350ad21374ca; KPI glass surfaces 771464e0d9e6c95c5f347d6caeeac70881706df9; preview-only CTA 2c0af9a877a7d437f745a54510948686f97fe71e.
- These changes and the earlier toggle/portrait refinements remain unverified by CI and real-device screenshot comparison.


## Native 3D interaction and motion — 2026-11-28
- Added lib/widgets/perspective_tilt.dart: bounded Flutter Matrix4 perspective, pointer-following hover, touch-drag tilt, small Z lift and press compression. Reduced-motion mode disables spatial movement.
- Added perspective interaction to four KPI tiles, member/payment/whey panels, sponsored campaign footer/banner surfaces and contextual rail items. Context detail replacement now has a short fade/slide/scale/shallow-perspective hand-off.
- Added a focused widget regression test for mouse, touch, reset-to-neutral and reduced-motion behavior.
- No Three.js, WebGL, Unity/3D engine or additional pubspec runtime dependency was added. 3D is native transform-based UI depth, not a full mesh scene.
- Installed MIT guidance from ariaramin/flutter-skills: Flutter Motion Engineering and Flutter UI Performance Engineering, with references, original MIT LICENSE files and upstream provenance. Existing Unslop/Animmaster/Skiper/Vengeance references remain.
- Motion contract and tokens: docs/BADGYM_MOTION_SYSTEM.md.
- Owner-provided PulseVault art is reused unchanged; no new raster art or duplicate derivative pack was made.
- CI, real Android interaction, frame pacing and screenshot overlay/diff on physical Xiaomi device remain to be verified on the latest commit. Do not call this pixel-perfect or device-certified until those checks exist.


## Verified native 3D QA build — 2026-11-28
- Final code/test head for the motion pass: feb2d0757861c4e094b2c2b2dc62652ba40c9f5c.
- GitHub Actions run #46168361203 SUCCESS: https://github.com/explorelearningvisit-boop/productionreadymembercard/actions/runs/46168361203.
- Passed: PulseVault audit, formatting, Flutter analyze, complete widget suite including perspective mouse/touch/reduced-motion regression, coverage artifact, optimized ARM64 release build, APK signature verification and artifact upload.
- APK size: 18,947,786 bytes (18.9 MB). SHA-256: a384a71d4d16f0e7f2fc31d8ddefe0ffb8f6ef18e898c36de8b8083dcaccef0d.
- Artifact: bad-gym-member-card-arm64-release, ID 15272457149, ZIP size 10,766,526 bytes; retention until 2026-12-12.
- Signature verified using APK Signature Scheme v2. CI reports the signer certificate CN=Android Debug; this is an installable QA build, not a privately keystore-signed Google Play production release. Do not describe it as production-key signed.
- Firebase Test Lab/App Distribution skipped because Google/Firebase credentials are not configured. Physical device interaction, thermal/frame pacing and aligned screenshot overlay against the owner’s Xiaomi capture remain unverified.
- APK was extracted from the verified GitHub artifact and SHA-256 rechecked against the CI log.


## Gym Intelligence & Activity System — implementation batch (2026-11-29)

Owner-approved decisions consolidated:
- Member + Owner/Manager contexts share one event domain.
- Top row is a fixed-height Event + Smart Context strip; it never duplicates identity already shown by Member Intelligence.
- Critical alerts persist until resolved; P1 high alerts stay prominent until acknowledgement and remain in incident history.
- Advertisements are P3 Information-only; never replace P0/P1.
- Visit, Workout/PT Session, Payment, Staff Shift and Work Task are separate records.
- Member Journey and Gym Live Timeline are distinct filtered projections.
- Acknowledged is not Resolved; resolution requires a note and each transition is retained.

### Files added/changed in this batch
- Added `lib/data/gym_activity.dart`: event, priority, visit, workout-session and incident history types.
- Added `lib/data/activity_demo_data.dart`: Ashwani's two-visit day (first visit 17 minutes with no workout; second visit with one session and no confirmed exit), Ankit's separate payment, trainer/housekeeping shifts, cleaning tasks and training-only incident samples.
- Added `lib/data/gym_activity_store.dart`: local event/visit/session/incident state, start/pause/resume/end workout actions, explicit visit check-in/checkout, incident report and valid state transitions, Admin preferences and protected Safety/System categories.
- Added `lib/screens/activity_center_screen.dart`: Member Journey, Gym Timeline, Incidents and Admin tabs, manual local incident form, acknowledge/assign/in-progress/resolve-with-note/close/reopen flow.
- Added `lib/widgets/workout_session_controls.dart` and placed Member-side Start/Pause/Resume/End controls in the scrollable Activity Center → Member Journey, not the fixed-height dashboard overview, preserving the approved 360dp dashboard geometry.
- Updated `lib/screens/member_dashboard_screen.dart`: replaced old permanent Check-in/Freeze top pair with the fixed two-card Intelligence Strip; routine events rotate per local preference, P0/P1 take priority, taps open Activity Center, and Freeze preview is accessible from the member profile rather than occupying the top-right context slot.
- Updated `test/widget_test.dart` and added `test/activity_center_test.dart` for no duplicate identity, timeline navigation, visit/workout separation, no false checkout, workout pause/resume/end, checkout interruption, incident lifecycle/manual reporting, persistent P0 and protected Admin settings.
- Added `docs/BADGYM_INTELLIGENCE_ACTIVITY_SYSTEM_SPEC.md` and updated DESIGN/master visual spec to supersede the old Check-in/Freeze top row.

### Data and safety rules implemented in local demo
- No automatic workout on check-in.
- One visit supports zero/multiple sessions.
- Ending workout does not check out.
- No checkout inferred from payment, inactivity or workout end.
- Active workout at explicit checkout becomes Interrupted, not Completed.
- Ankit's payment stays in Gym Timeline and is not attached to Ashwani's Member Journey.
- Demo Chest Press/Medical records are explicitly labelled Training Scenario and excluded from real top-strip critical override.
- Critical alert override survives strip-off preference; Safety/System event capture categories are locked on.
- Demo UI explicitly says live API is not connected; manual medical report says it is not sent to emergency services.

### Validation boundary — do not overclaim
- Source/tests were prepared and pushed for GitHub CI; final format/analyzer/widget-test/ARM64 results are pending for this implementation commit.
- The local store is in-memory demo state only. No backend persistence, auth, API, RLS/tenant enforcement, realtime subscriptions, real gate/RFID/IoT data, real payment integration, push/SMS/voice delivery, server-side escalation, durable offline queue, ad campaign analytics or emergency-service dispatch has been integrated.
- Admin switches are local-preview settings, not secure production authorization. Production roles and permissions must be enforced by the backend.
- Firebase Test Lab/App Distribution credentials are not configured; physical Xiaomi 11i interaction, aligned screenshot diff and frame-pacing QA remain separate tasks.
- Do not distribute an older Build #797/#798 APK as containing this feature. Only a fresh successful run for the new head can verify a new QA artifact.


### Follow-up responsive/test corrections
- Removed the full WorkoutSessionControls panel from the fixed-height Workout overview because it overflowed the compact mobile dashboard; the same controls are now in the scrollable Member Journey.
- Reduced the compact Smart Context detail to a single ellipsized line to prevent the 320dp-width header from overflowing while retaining the standard 360dp card design.
- Replaced the incident-report dialog's externally disposed text controllers with dialog-owned State controllers to avoid disposing TextFields before their route unmounts.
- Updated timeline and admin widget tests to scroll lazy list content into view; updated the top-strip test to expect no permanent Demo Offer / Freeze card.
- The next CI run must verify formatter, analyzer, all widget tests and ARM64 QA APK before calling this feature build verified.


## Supplied commerce + 3D dashboard references — 2026-11-29
- Reviewed all ten owner-uploaded references: Swadeshi product/device hero, isolated egg pack, DigiHaat social promotion, Licious home/category screens, Flipkart Minutes carousel promotion, the white/lime BAD GYM 3D dashboard, the eight-theme dashboard collage and the pink beauty campaign poster.
- Added docs/SUPPLIED_REFERENCE_ANALYSIS_2026-11-29.md with per-image findings, token mapping, integration boundaries and validation criteria.
- Updated DESIGN.md: Emerald + Pearl remains the approved authority. The 3D white/green reference informs tactile pearl surfaces, member hierarchy and KPI/analytics composition; shopping references inform search, category filters, paired campaign banners, product cards and reward storytelling only.
- Implemented/retained native Flutter partner discovery in Body → Nutrition: searchable preview campaigns, Protein/Strength/Nutrition/Wellness categories, featured campaign, product carousel, no-results state and clear-search action. No checkout, inventory, delivery estimate, external purchase or live price is implied.
- Implemented/retained Payment → Rewards preview: tappable rewards banner, visit/training/renewal milestones and explicit not-connected state. No points balance, cashback or redemption is fabricated.
- Reused existing PulseVault artwork unchanged. No new raster asset, duplicate, crop, recolor or converted asset was committed. The generated dashboard concept is design exploration only and is not runtime artwork.
- Added widget coverage for module selection, store search/no-results/clear, category filtering, campaign preview and rewards banner/preview.
- CI Build #822 on a578bff40fecea10da6d9fb45069bb3bd7185c70 failed only in the newly added widget test: it attempted to tap the Body contextual navigation item before selecting the Body KPI, while the rail correctly displays only the active module's destinations. Format and analyzer passed; existing tests passed. Fixed the test sequence by selecting metric-body and metric-payment before their respective contextual destinations.
- Follow-up runs #825–#827 were cancelled by newer pushes while the reference-analysis documentation was committed. Latest Build #828 is queued for commit 374c7ded79555417b4735a10afcda7d2c7d359ae: https://github.com/explorelearningvisit-boop/productionreadymembercard/actions/runs/46291287248.
- Not yet verified: latest CI, real 320/360/390dp Flutter captures, aligned 360dp screenshot overlay/diff, physical Xiaomi 11i install/interaction and frame pacing. Do not claim 100% pixel parity or a completed APK until those gates pass.

## Owner screenshot and banner follow-up — 2026-11-30
- Reviewed the two newly uploaded full dashboard screenshots as composition references. Wine + Pearl remains the current runtime direction; the alternate gold shell is not silently mixed into the approved frame.
- Reviewed the new 981×343 RGBA BAD GYM / Check-in / Freeze / notification strip and two close-up crops. The full strip is a separate violet-themed, pre-rendered UI header with baked-in labels/actions; using it behind live widgets would duplicate actions and conflict with the Wine + Pearl native Flutter header. The two cropped fragments are not runtime assets. Neither was copied into the app.
- Reworked the top whey creative placement from a generated burgundy/liquid-painted backing to the warm Pearl surface. Text now uses ink/emerald for contrast; the owner-supplied protein image remains a contain-fit foreground cut-out.
- Renamed the check-in source label to “ENTRY SOURCE” in seeded and newly recorded event data. The routine right-hand strip now follows the new owner reference with a native Freeze preview; P0/P1 events still override it with smart context.
- Selected KPI artwork now receives a restrained 220 ms scale emphasis while the selected state changes; its existing finite artwork entrance and reduced-motion behavior remain intact.
- Body Overview now gives the owner-supplied Fat Loss art a larger hero slot and shows BMI/measurement values as “Not recorded” rather than leaving an unexplained blank region or inventing body data.
- Added focused widget assertions for the entry-source label, pearl campaign surface and larger Body Overview asset slot.
- Validation pending for this source batch: Dart formatting, analyzer, widget tests, ARM64 release QA APK and signature verification. Physical Xiaomi 11i screenshot overlay/diff and frame-pacing remain separate checks.

- Follow-up: reconstructed the uploaded Check-in + Freeze reference as native Flutter UI rather than embedding its violet, pre-rendered header. The Freeze card opens the existing honest preview sheet; urgent incident context remains higher priority.
- Corrected a bracket mismatch in the whey row detected by Build #839 at Dart formatting. Build #839 did not reach analyzer/tests/ARM64 build; a fresh run is required for the repaired head.

- Follow-up: the left strip now pins the active visit's real Check-in event while a visit remains open, falls back to the latest event when no visit is open, and still lets P0/P1 incidents override normal activity. This avoids showing a payment/workout event in place of the current entry state.

## Owner correction — final Pink + Pearl dashboard — 2026-11-30
- The second uploaded screenshot (1000323408.png, 921×1536) is the final visual authority. First is inspiration only; third is rejected current output. Pink + Pearl supersedes earlier Wine + Pearl.
- Updated semantic tokens and all-plan frame/canvas/rail/check-in/progress palette, brand header, event strip and Freeze surface.
- Added reusable Member Rewards banner slot after the four KPI cards. The preview states that the baked 250 Points is sample artwork only; no points balance or redemption service is connected.
- Exact banner crop: x=20..901, y=726..889, 881×163px. Source screenshot SHA-256 5422dab59912b8dcad21fa21782f457da6f5c1409ee9eb921d6a46502612cc95; crop SHA-256 3b9e22fc0cc3e0350d6788f2841136a894eb9ed5bf18ac792531d0bef57f81c8; WebP runtime candidate SHA-256 d5281ed3edf906cd1f27c00c8c6b9b6371de836049f105e22ac2e1d982e9691b.
- Screenshot source does not contain recoverable 8K detail. Native 881px crop is high-density for 360dp; no fake 8K claim.
- Binary asset upload into Git tree is still pending; widget has a native fallback. Do not mark production-ready until actual binary is committed, pubspec updated and CI passes.
