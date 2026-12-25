# BAD GYM design language (owner reference boards → studio)

Owner ke reference boards (Style Guide, Pinterest-white dashboard,
pastel store dashboard, BAD GYM light member screens) se liye gaye
combinations studio ke token sets mein built-in hain. Token set tap
karne se (Box/BG → Tokens) palette turant studio ke saare colour
pickers mein aa jata hai, aur canvas background bhi usi palette ke
pehle do colours ka gradient ban jata hai — ek tap mein poori
design direction.

## Built-in palettes (kBuiltinTokenSets)

| Set | Colours (hex) | Mood / source |
|---|---|---|
| Emerald Pearl | #0F172A #FFFFFF #10B981 #3B82F6 #8B5CF6 #F59E0B #EF4444 #06B6D4 | original dark studio |
| Neon Iron | #111827 #A3E635 #22C55E #38BDF8 #FACC15 #F43F5E #FFFFFF #64748B | current Neon Iron dark |
| Purple Neon | #312E81 #A855F7 #EC4899 #06B6D4 #FACC15 #FFFFFF #7C3AED #22D3EE | purple neon |
| Gold Luxe | #78350F … (gold family) | premium gold |
| Light Fusion | #FFFFFF #F1F5F9 #E2E8F0 #FEF9E7 #ECFDF5 #EFF6FF #FDF2F8 #FEF3C7 | whites + pastels |
| **Neumorph Soft** | **#ECF0F3 #FFFFFF #7B81BE #6B92E5 #F88AB0 #A6B4C8** | **Style Guide board** |
| **Pastel Store** | **#FBF7FF #8B7CF6 #FDE7F1 #E3F2FD #FFF3E0 #E8F8F0** | **pastel e-commerce board** |
| **Clean White** | **#FFFFFF #F8FAFC #0F172A #10B981 #F59E0B #3B82F6 #EC4899** | **white Pinterest-style board** |

## Neumorphism (Style Guide specs)

- Bottom shadow layer: offset (+10, +10), blur 24, opacity 70%, colour #A6B4C8
- Top layer: offset (-12, -12), blur 20, opacity 80%, colour #FFFFFF
- Surface: #ECF0F3, shapes #7B81BE / #6B92E5 / #F88AB0
- Studio mein: **Neumorph preset chip** (Img/Anim tab) ek tap mein
  shadowBlur 20 + #A6B4C8 shadow + #ECF0F3 fill + radius 24 lagata
  hai — hamara shadow model single-shadow hai, isliye do-layer
  neumorphism ka soft approximation hai; sliders se tune karo.

## Typography scale (Style Guide board)

- Heading 1: 24px Bold · Heading 2: 18px Medium · Heading 3: 14px Regular · Heading 4: 12px Regular
- Studio mein per-text Font Δ / Weight / Family chips (Text tab) se
  har text par lagu hota hai.

## Per-component styling checklist (Box/BG + Img/Anim tabs)

- Background: BG Tint (flat) / BG2 (gradient stop) / Set BG Img
- Border: uniform Border + per-side B.Top/Right/Bottom/Left
  (har side alag ghata-badha sakte ho — gold frame par bhi)
- Radius, Opacity, Shadow + Shadow colour, Blur
- Effects presets: Soft Shadow, Glow, Neumorph, Fade In, Pop In, Float
- Text: colour, size Δ, weight, family, rename — har text layer par

## Honest limits

- Internal widget decorations (jaise gold frame ki apni border,
  tile gradients) studio border se *upar* paint hote hain — studio
  border unke upar bhi dikhta hai, lekin andar ki hardcoded border
  width nahi badalti. Final design bake ke time (Design File
  workflow) ye values source mein permanently lag jati hain.
- Do-shadow neumorphism ke liye model extension chahiye hoga.
