# BAD GYM — Pink + Pearl implementation progress

Updated: 2026-11-30  
Branch: `grok/purple-neon-member-dashboard`

## Verified dashboard build — Build #853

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
