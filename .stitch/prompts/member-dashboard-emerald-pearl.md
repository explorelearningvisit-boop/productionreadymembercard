# Stitch prompt — BAD GYM Emerald + Pearl member dashboard

Create a native mobile design reference matching the owner-approved images 2 and 7 from the 2026-12-03 upload, using image 8 only as a contact sheet for identifying individual assets. The installed app shown in image 1 is the implementation to align.

**PLATFORM:** Native mobile dashboard reference, logical width 360dp; validate 320/360/390dp and 560–800dp usable heights. Portrait reference ratio 691×1536. Do not invent a tablet layout.

**STYLE:** Bright Pearl White + pale mint canvas, Emerald Green activity shell, crisp glass-like card edges, restrained highlights and shadows, bold PlusJakartaSans typography, champagne Gold Plan. No black/dark background. Purple is limited to Workout and approved sponsor artwork; blue is limited to freeze/payment semantics; rose/red denotes due payment and absence.

**PAGE STRUCTURE:**
1. BAD GYM / Member Intelligence header with notification count.
2. One integrated activity shell showing current Check-in or Check-out plus Freeze Plan context.
3. Member identity card with portrait, ID, age/gender, Gold Plan and Active.
4. Side-by-side Payment Due and MuscleBlaze Creatine Pro promo cards.
5. Membership progress at 22/30 days, 8 days left, 73%.
6. Four full-width KPI tiles: ATTENDANCE 81%, WORKOUT 58 min, PAYMENT ₹500 Due, BODY 69.5 kg. Include trends and paired product offers; all text remains live/native.
7. Chevron to toggle the detail workspace.
8. Expanded state includes dynamic vertical contextual rail under the KPI row and the selected module detail panel.
9. Showcase state includes the BAD GYM Intelligence banner and Exclusive Gym Offers banner.

**COLLAPSE RULE:** The toggle hides only the lower workspace. Header, profile, payment/offer, progress and KPI cards keep exactly the same heights, typography, image sizes and proportions for the same device. Never scale or squash the top summary after toggle.

**ASSET RULES:** Reuse the repository's individual PulseVault assets, never the whole screenshot/contact sheet. Use native Flutter text, icons, buttons and data; keep cut-outs proportional with BoxFit.contain. Keep sponsor art, brand and offer paired, clearly labelled Demo/Preview when unverified.

**DATA:** Preserve Ashwani Kumar Singh, member ID IN-UP-VNS-22110-BG-000348, 28 yrs, Male, Gold Plan, Active, 22/30 days, 8 days left, 73%, ₹500 due, 81% attendance, 58 min workout and 69.5 kg. No invented live values.
