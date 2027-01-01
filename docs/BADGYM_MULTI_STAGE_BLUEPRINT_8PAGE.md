# BAD GYM — Deep Multi-Stage Architecture, UI/UX Cure & AI Autonomous Studio Plan (`313` → `317 BADGYM`)

> **ईमानदार आत्म-समीक्षा (`312 BADGYM` Live Phone Telemetry):**  
> यह दस्तावेज़ बिना किसी बनावट के लाइव फोन (`localhost:41177`, `393×825` viewport, `78` measured elements) से निकले वास्तविक डेटा और पिछले स्क्रीनशॉट्स के आधार पर बनाया गया है।

---

## Stage 0 (Observed Truth) — डैशबोर्ड क्यों ख़राब और ढका हुआ दिख रहा है?

`:8766/agent/pixel-audit` व `:8766/agent/spatial-map` से सीधे मिले **असली नंबर**:
1. **`occlusionCount: 8` — Studio टूलबार्स खुद डैशबोर्ड को ढक रहे हैं:**
   - `CanvaTopBar` (`y: 31..67`) सीधे ऊपर के `CheckIn` (`CheckIn:Title` **86% ढका**) और `Freeze` (`Freeze:Title` **100% ढका**) के ऊपर बैठता है।
   - `CanvaRightRail` (`x: 333..389`, `w: 56`) दाईं ओर `BellBadge` (**100% ढका**), `Progress:Pct` (**100% ढका**), `PromoGfx`, और `Body` KPI कार्ड (`Body:Label` **60%**, `Body:Trend` **62%**, `Body:Val` **60%**, `Body:Offer` **48% ढका**) पर चढ़ता है।
   - खोलने पर `5-LAYER EXPLORER` कार्ड स्क्रीन के बीच (`Ashwani Kumar Singh`, `Pay+Promo`, व KPI शीर्ष) के ऊपर तैरकर डैशबोर्ड को ही छिपा देता है।
2. **`overlapCount: 5` + ख़राब Typography/Spacing (Source Code में जड़):**
   - `PayKPI:Val` (`x:209, y:349, w:71, h:19`) और `PayKPI:Due` (`x:258, y:355, w:21, h:12`) **100% आपस में टकरा रहे हैं**।
   - सभी 4 KPI कार्ड्स (`Attend`, `Workout`, `PayKPI`, `Body`) सिर्फ `92px` चौड़े हैं और उनके `:Offer:Pill` (`h: 24`) सीधे `:Offer` टेक्स्ट के साथ **100% overlap** करते हैं व जूते / डम्बल / SBI कार्ड / बॉडी आर्ट पर चढ़ते हैं।
   - `PromoGfx` (`Creatine jar`, `x:289, y:177, w:90, h:60`) `PlanPill` (`Active`, `Gold Plan`) और `Amazon` स्ट्रिप के ऊपर ओवरफ्लो होकर भीड़ बनाता है।
   - `Info:Badge BG215` (`h: 9`), `Info:Age` (`h: 9`), `Info:Gender` (`h: 9`), `Pay+Promo:Label` (`h: 9`), `Pay+Promo:Sub` (`h: 7`), `Pay+Promo:CTA` (`h: 8`) **7–9dp** जितने छोटे और सटे हुए हैं — पढ़ना कठिन है।
3. **Why Cursors Felt Unhelpful & Non-3D:**
   - अब तक कर्सर केवल ऊपर से `dp-edit` (border/opacity) कर रहे थे, जबकि असली लेआउट दोष [`lib/widgets/member_pass_widgets.dart`](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/member_pass_widgets.dart) व [`lib/screens/member_dashboard_screen.dart`](file:///data/user/0/ai.antigem/files/home/projects/bad-gym/lib/screens/member_dashboard_screen.dart) के core spacing, font-size, और banner containment में हैं।
   - साथ ही NOCA `vision` को पूरे cluttered screen की बजाय **Zoomed Target Crop PNG + 3D Coordinate Topology Map (`zDepth`, parent, siblings, occludedBy)** मिलना ज़रूरी है।

---

## Stage 1 (`313 BADGYM`) — Zero-Occlusion Figma/Canva Safe Artboard & Slim Edge UI
- **लक्ष्य:** जब Studio खुले, तब कोई भी toolbar या panel डैशबोर्ड को कभी न ढके (`occlusionCount: 0`)।
- **कैसे:**
  1. **Auto-Fit Artboard Inset:** Studio ON होते ही डैशबोर्ड कैनवास को पूरे स्क्रीन के पीछे दबाने के बजाय `topChrome` नीचे और `rightChrome` बाईं ओर **Figma/Canva की तरह सुरक्षित बीच में scale-fit (`~0.84x` या inset frame)** करना ताकि `CheckIn`, `Freeze`, `BellBadge`, `Progress:Pct` और `Body` 100% खुले रहें!
  2. **Slim Edge `5-LAYER EXPLORER`:** बीच स्क्रीन पर बड़ा modal खोलने की जगह ऊपर/नीचे **1-row compact horizontal chip strip** (`01 CheckIn · 02 PassFrame · 03 Pay+Promo · 04 Progress · 05 Attend`) + कोने में 1 छोटी **floating micro-badge**!
  3. **Smart Auto-Retract Toolbars:** `Drag Bar`, `TopBar`, और `RightRail` बिना छुए 3s में पतले **44–48dp corner handle** में सिमटें; छूते ही `240ms easeOutCubic` से खुलें।

---

## Stage 2 (`314 BADGYM`) — Core Dashboard Source UI/UX, Typography & Overlap = 0 Fix
- **लक्ष्य:** असली consumer dashboard (`member_pass_widgets.dart` + `member_dashboard_screen.dart`) की भीड़भाड़, छोटे फ़ॉन्ट व टकराव को जड़ से ठीक करना (`overlapCount: 5 -> 0`)।
- **कैसे:**
  1. **Typography & Spacing Scale (Awwwards Hierarchy):**
     - `Info:Name`: crisp weight + breathing gap (`>= 6dp` नीचे); `BG215 / 28 yrs / Male` `7–9dp` से बढ़ाकर साफ `10.5–11.5sp` tabular spacing।
     - `Pay+Promo` (`₹500 Due` + Date + Amazon/Offer): अंदर साफ़ 2-column grid ताकि न `Due` टेक्स्ट चिपके और न `Sub` धुँधला हो।
  2. **`PromoGfx` & Badge Containment:** `Creatine jar` को dedicated right visual pocket (`y: 180..234`, capped width `72dp`) में रखना ताकि `Gold Plan >`, `Active` और `BellBadge (6)` पर कभी न चढ़े।
  3. **KPI Cards (`Attend`, `Workout`, `PayKPI`, `Body`) Overlap = 0:**
     - `PayKPI` में `₹500` व `Due` अलग `Row/Baseline` पर (`0%` overlap, अभी `100%` overlap है)।
     - चारों `:Offer:Pill` CTA buttons को 3D artwork के **साफ़ नीचे footer slot** में anchor करना और सभी internal `Sibling` collision `5 -> 0` लाना।
  4. **60/120Hz Micro-Motion by Default (`user-member-app` सहित):** Subtle entrance stagger (`easeOutExpo`), press scale (`0.97` SpringSimulation), व live hover/glow aura — `disableAnimations` का पूर्ण सम्मान।

---

## Stage 3 (`315 BADGYM`) — Deep SQLite Element-to-Source Brain & Daily Auto-Training
- **लक्ष्य:** AI या कोई भी कर्सर किसी चीज़ को खोजने में 10 सेकंड/हज़ारों टोकन खर्च न करे।
- **कैसे:**
  1. **78-Element Live Graph Table (`element_source_map` in `repo_knowledge.db`):**
     - हर UI element (`CheckIn`, `PassFrame`, `Info:Name`, `PayKPI:Due`, `PromoGfx`, आदि) के साथ सीधे **exact Dart file (`member_pass_widgets.dart:1369`)**, live `rect (x, y, w, h)`, font, theme token, और allowed mutations pre-mapped रहें।
     - **0-ms Cache Lookup + Self-Healing Miss:** न मिलने पर केवल project roots का bounded scan -> atomic SQLite UPSERT।
  2. **Daily Incremental Self-Improvement:** हर edit के `before/after` pixel-audit score, latency, और user accept/undo feedback से model selection weights व `~/.antigem/datasets/badgym_sft_daily.jsonl` रोज़ अपने-आप बेहतर होते रहें (बिना किसी API key को लीक किए)।

---

## Stage 4 (`316 BADGYM`) — Sanctioned Multi-Model Council, 3D Crop Vision & Self-Editing Cursors
- **लक्ष्य:** हर उपलब्ध मॉडल अपनी क्षमता और रीजनिंग स्तर (`low`/`med`/`high`) के हिसाब से असली स्क्रीन देखकर सोचे, सीखे और सुधार करे — **बिना किसी नियम/सुरक्षा बाईपास के**।
- **Model Tiers (Sanctioned Paths Only):**
  - **Tier Fast/0-Cost:** Local SQLite Brain (`<5ms`) + OpenCode Free Models (`muse-ember-1.1-free` Vision, `nemotron-3.5-super-vl-free`, `nemotron-3.5-lightning-free`, `deepseek-v4.1-flash-free`, `hy4-flash-free`, `iceman-free`, `crux-alpha-free`)।
  - **Tier Precision & Strategy:** Codex CLI (`gpt-6-luna` / `gpt-6-astra`) + OpenCode/OpenRouter (user-configured keys in `~/.antigem/openrouter_keys.json` + Google `gemini-3.8-flash` / `gemini-4-hydrogen` / `gemini-helium` जब authenticated हों)।
- **3D Spatial + Target-Crop Vision Grounding:**
  - कर्सर को पूरे cluttered screen के साथ **zoomed PNG crop (`x,y,w,h + 24px margin`) + 3D spatial neighbors** मिलेगा, इसलिए मॉडल सच में देख सकेगा *"Text cut रहा है"* या *"Creatine jar button ढक रहा है"*।
  - **Think → Act → Critique → Micro-Correct:** एक कर्सर resize करे, helper QA कर्सर contrast चेक करके बोले *"1.8:1 हो गया — backplate #E60B1018 जोड़ो"*, फिर fix करके verify होते ही सभी कर्सर साफ park हो जाएँ।
  - **Visual Diff Source-Sync:** Live में सफल हुए layout fixes (जैसे fontSize, padding, width) को approved diff के रूप में Dart source में propose/commit करने का सुरक्षित pipeline।

---

## Stage 5 (`317 BADGYM`) — GitHub/YouTube Craft Harvester & Global Alpha/Beta Release Gate
- **Periodic Knowledge Scout (Safe Public Only):** Public MIT/Apache GitHub design systems & Flutter shader/motion recipes को sandbox-validated checklist में बदलना (कभी बिना अनुमति/लाइसेन्स के कोड कॉपी नहीं, कभी CAPTCHA/login बाईपास नहीं)।
- **Global Alpha/Beta Hardening:**
  - `user-member-app` (`kIsUserEdition = true`): debug server `:8766` व Bridge को compile-time strip, ProGuard/R8 release shrink, zero hardcoded secrets।
  - **Device & A11y Matrix:** `320×568`, `360×760`, `393×825`, `430×932`, landscape/tablet split, notch/keyboard `SafeArea`, `textScaler 0.85..1.35`, `>=48dp` touch targets, `flutter_a11y_agent` 0 critical/high defects, Impeller 90/120Hz frame-time gate (`<= 1 `BackdropFilter` hero layer`)।
