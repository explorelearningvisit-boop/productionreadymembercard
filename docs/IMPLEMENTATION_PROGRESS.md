# BAD GYM — Pink + Pearl implementation progress

Updated: 2026-11-30  
Branch: `grok/purple-neon-member-dashboard`

## Latest verified branch state — Build #864

- Verified branch HEAD: `0b99b7ce93caa6d667f67198c6e0b7096a5d4a94` (`Map Recovery category to the original whey recovery artwork`).
- GitHub Actions run #864 completed successfully on 2026-11-30; an ARM64 QA APK artifact was uploaded (artifact ID `15359299814`).
- PulseVault audit: **35 image files audited, 0 missing**. Source-image archive artifact: `15359034740`; audit report artifact: `15359434280`.
- Dart formatting, Flutter static analysis, all widget tests, ARM64 release APK build, and APK v2 signature verification passed.
- Recovery shop category and its campaign now use the original `06_whey_recovery_tub_cutout.png` asset and distinct `wheyRecovery` campaign entry; campaign placement inventory is 11.
- Firebase Test Lab and Firebase App Distribution were skipped because Google Cloud/Firebase credentials were unavailable to the workflow.
- **Pixel-perfect is not yet certified:** this run produced no physical Xiaomi 11i capture/overlay. The physical-device screenshot comparison remains a release gate.
- Mobbin MCP access is unavailable under the connected plan recorded in `docs/GOOGLE_STITCH_INTEGRATION.md`; no Mobbin reference screen is claimed.

## Historical verified dashboard build — Build #853

- Verified code commit: `8adf141f89a2fc0d6cc3a99738bd470628c44385`.
- Owner-approved Pink + Pearl reference retained; native Flutter/Dart implementation preserved.
- Dashboard shell capped at 420dp on wide viewports; Rewards foreground banner capped at 360dp and kept at its native 881:163 ratio.
- Dashboard vertical budgets are responsive across 560–800dp; full-height KPI row is 125dp and compact member identity/Rewards module states are covered by regression tests.
- Member Rewards uses the owner-uploaded transparent foreground asset with native Flutter background, title, subtitle and illustrative 250 Points pill. No live rewards balance or redemption service is claimed.
- PulseVault now has 35 semantically named active image files, a 35-entry manifest and `ASSET_CATALOG.md`. Opaque hash/WhatsApp export filenames were renamed by reusing their original Git blobs byte-for-byte.
- Removed the duplicate `fat_loss_support_tub.png` path; the identical original binary remains as `04_fat_loss_support_tub_cutout.png`.
- CI Build #853 passed: PulseVault audit, Dart formatting, Flutter static analysis, all 40 widget tests, optimized Android ARM64 release APK build, APK v2 signature verification and artifact upload.
- APK size: 26.3 MB. SHA-256: `1fc9ab9398776244e8022b0b97af00c377acf3abca7aa54994d01fe139e40c6f`.
- APK is signed with the Android Debug certificate (certificate SHA-256: `6e577e4375583663689de2edcf3c70de4faaab848acfb9ee0c52106cd09829fb`). It is an installable QA build, not a Play Store production-signed release.
- GitHub artifact: `bad-gym-member-card-arm64-release`, artifact ID `15356936097`.
- Firebase Test Lab and Firebase App Distribution were skipped because cloud credentials were not available to this run.

## Remaining release gates

- Run Firebase Test Lab with configured cloud credentials.
- Install and verify on the physical Xiaomi 11i: screenshots at 360dp, touch targets, QR/notification actions, animation/reduced-motion behaviour and frame pacing.
- Replace demo member/campaign data and preview-only actions with the approved production API, rewards, payment and membership services before a live customer release.
- Use the organization's production signing key for the Play Store release. Never distribute the Android Debug-signed QA APK as a production release.
