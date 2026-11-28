---
name: Fix collapsed dashboard, KPI hierarchy and campaign placement
assignee: flutter-ui-engineer
project: member-intelligence-dashboard
---

Implement the owner screenshot repair on `grok/purple-neon-member-dashboard` and preserve all unrelated branches.

Acceptance criteria:
1. Details OFF removes the entire lower rail/detail workspace and contracts the full Emerald frame to its natural dashboard height. There must be no white/pearl void or border extending to the old viewport height. Details ON restores the complete detail workspace. No RenderAnimatedSize self-layout exception is allowed.
2. At 320/360/390dp widths and short heights, no RenderFlex overflow or clipped headline/trend appears.
3. KPI headings are compact and inline with trends: Attendance +6%, Workout +12%, Payment DUE and Body −0.8kg. Values (81%, 58 min, ₹500, 69.5kg) remain dominant.
4. Product art gets the main visual space. Remove miniature duplicate ad art, AD/button/chevron copy and independent sponsor buttons. The KPI card itself is the sole module-selection action; touching the static campaign label bubbles to that same parent action.
5. The Attendance analytics header uses the original Protinex creative from PulseVault. Workout overview shows Creatine, Payment overview SBI, and Body overview Fat Loss. Each is labelled Demo and paired with the relevant member data.
6. Check-in retains the existing member cut-out without generated geometric header painters. Freeze uses the existing snowflake graphic. Gold portrait uses its existing backplate. Never modify source binary assets or fabricate unavailable art.
7. Test source image registration, module routing, campaign placement, shell geometry, no separate ad tap, reduced motion and responsive sizes.
8. Run format, analyzer, full widget suite and ARM64 CI on the exact final HEAD. Record APK size/hash/signing and distinguish CI from physical-device validation.
