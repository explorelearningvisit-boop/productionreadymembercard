---
name: Fix dashboard collapsed layout, KPI hierarchy and campaign placement
assignee: flutter-ui-engineer
project: member-intelligence-dashboard
---

Implement the owner screenshot repair.

Acceptance:
1. Details OFF shrinks the entire decorated shell; no blank pearl space remains inside the old full-screen border. Details ON restores rail and detail content. Reduced motion is respected.
2. KPI headers are compact. Attendance +6%, Workout +12%, Payment DUE and Body −0.8kg sit inline. The main values remain prominent.
3. Product art gets the majority of each KPI card. Remove the duplicate thumbnail/AD/button/chevron footer. The whole KPI card is the only module-selection action.
4. Matching original Protinex, Creatine, SBI and Fat Loss creatives appear with their respective module overview data and are marked Demo. No separate ad redirect/action.
5. Check-in uses the existing member cutout without generated geometric painter effects. Freeze uses the existing snowflake; do not fabricate a bottle missing from the pack.
6. Gold portrait uses the existing Gold backplate only. Do not alter source binaries.
7. Add regressions for shell geometry, KPI routing, campaign placement, source images and compact sizes.
8. Run format, analyze, full widget tests and ARM64 CI. Report checksum/signature and device-test status accurately.
