# MotionSites Awwwards Extraction & BAD GYM Dashboard Variations

Source video: https://youtu.be/hWrcDc21Vdo (*"Prompts Aren't Enough: 100+ Skills for Awwwards-Style Websites"*, MotionSites AI, 18m38s)  
Primary MIT repos analyzed: `Motionsites-AI/cinematic-scroll` & `Motionsites-AI/claude-skill` (MIT License preserved; adapted 100% natively for Flutter / BAD GYM Studio).

## Extracted Knowledge Summary
1. **Why raw prompts fail vs. Skills:** Generic prompts produce generic "AI slop" boxes; durable quality comes from **3 Moves** (Specification -> Context -> Look-and-Fix Evaluation) backed by reusable `SKILL.md` & numeric surface/motion tokens.
2. **5 Practical Engineering Takeaways:**
   - Isolate complex visual features before merging into live trees.
   - Supply exact mechanic numbers (`blur(4px)` vs `blur(50px)`, `borderWidth: 1.4`, `650ms` cubic-bezier transitions) instead of vague adjectives.
   - Modularize skills (`craft.md`, `review.md`, `surfaces-and-buttons.md`, `type-and-text-motion.md`) under version control so every AI iteration reads consistent invariants.
   - Run **Look-and-Fix** on real clean captures (`?clean=1`) — target rubric score >= 8/10 with 0 overlaps & >= 4.5:1 text contrast.
3. **Gym Reference Extraction (`gym-flythrough.md`):** Copperline Gym dark `#0F0B0A` stage + copper-apricot `#E8B48A` primary accent + crisp uppercase white metrics + dark translucent glass cards.

## 4 Generated BAD GYM Dashboard Variations (`tool/apply_awwwards_variations.py`)
| Key | Name | Canvas / Theme DNA | Accent & Surface Rules |
|---|---|---|---|
| `copperline_obsidian` | Copperline Gym Obsidian | Deep espresso charcoal `#FF0F0B0A` | Warm apricot hairline `#FFE8B48A`, `R=18`, `frostBlur=14`, bold Gold Plan |
| `liquid_emerald` | Liquid-Glass Hairline Emerald | Translucent midnight sea `#FF0A1416` | Gradient emerald rim `#FF10B981`, `frostBlur=18`, subtle chip `blur=6` |
| `editorial_bone` | Editorial Bone & Forest Couture | Architectural cream `#FFF4F1EA` | Deep forest accent `#FF1B4332`, espresso `#FF181614` ink, clean `1.2dp` borders |
| `cyber_bento_lime` | Cyber Midnight Bento & Lime | Obsidian bento slate `#FF0B0E14` | Electric lime `#FFB6FF2B` rim, `R=16`, high-contrast `#FFFFFFFF` figures |
