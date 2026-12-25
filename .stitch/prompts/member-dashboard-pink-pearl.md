> HISTORICAL / SUPERSEDED — This prompt describes the former Pink + Pearl direction. The current owner-approved prompt is [member-dashboard-emerald-pearl.md](member-dashboard-emerald-pearl.md). Do not use this file as the current visual authority.

# Stitch prompt — BAD GYM member dashboard

Recreate the owner-supplied mobile member dashboard screenshot as a native-app design reference. This is a member self-service screen, not a gym-owner analytics console.

**PLATFORM:** Mobile, phone-first; target 360dp logical width; verify 320/360/390dp. Keep the one-screen composition within 560–800dp usable height.

**PAGE STRUCTURE:**
1. **Brand header:** BAD GYM wordmark with the Gym Intelligence subtitle; menu on the left and notification and QR actions on the right.
2. **Activity and plan actions:** A wide recent workout/check-in activity card and a Freeze plan preview beside it.
3. **Member identity:** A portrait-led profile card with name, member ID, age, gender, Gold Plan badge and Active status.
4. **Payment and partner offer:** Payment Due amount beside a whey-product preview. Keep the sponsor artwork and copy paired.
5. **Membership progress:** Current day count, days remaining, percentage and a thin horizontal progress indicator.
6. **KPI row:** Four compact tiles for Attendance, Workout duration, Payment due and Body weight. Each tile has one large value, a short label and a small trend/semantic cue.
7. **Member Rewards:** A full-width banner directly below the KPI row. The athlete and gift sit at the two ends with open central copy space; the points pill is explicitly illustrative.
8. **Attendance Intelligence:** A compact donut/ring around the attendance percentage, four aligned status rows, streak/best/monthly summary and the October attendance calendar.
9. **Shop by Category:** Six evenly spaced image-led categories: Protein, Creatine, Pre-Workout, Accessories, Training Gear and Recovery.
10. **Contextual product promotion:** A low-height promotional strip using supplied product artwork. Keep price and discount copy out unless verified by the app.

**BEHAVIOR AND CONTENT:**
- Preserve the supplied reference's component order and visible member facts.
- The initial screen should not require vertical scrolling.
- Keep the details rail compact and clearly distinguish the current Home/Attendance destination.
- Tapping a shop category opens a filtered product-preview surface; previews must not imply checkout or verified partner inventory.
- Keep motion subtle: short fade/slide transitions and tactile press feedback; no ambient pulsing or endless shimmer.
- Use native text and native chart/UI elements; do not flatten the reference screenshot into a background image.
- Design output is a visual reference only. Translate accepted structure to the existing Flutter/Dart widgets; do not replace the native Android app with React or web runtime code.
