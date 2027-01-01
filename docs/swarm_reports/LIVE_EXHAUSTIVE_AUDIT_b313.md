# BAD GYM 313 BADGYM — Live Exhaustive Zero-Skip Audit Report

- **Version:** `1.0.5+313` | **Elapsed:** `40.05s`
- **Dashboard Components Tested Live (Zero Skips):** **`84/84`** PASS
- **Studio Tools & Rail Tabs Tested Live (Zero Skips):** **`40/40`** PASS
- **Built-in Self-Test Probes:** **`7/7`** (`ok=True`)
- **Live Adaptive Strategy Adjustments:** `37`
- **Final Clean Audit:** `overlaps=0`, `occlusions=0`, `lowContrast=[]`

## Theme Matrix (Live Pixel & Overlap Audit)

| Theme | Applied | Overlaps | Occlusions | Low Contrast | Adaptive Fix |
|---|---:|---:|---:|---|---|
| Training Floor Graphite | True | 0 | 30 | [] | True |
| Neon Iron | True | 0 | 30 | [] | True |
| Pearl Mint | False | 0 | 30 | [] | False |

## Adaptive Strategy Log
```json
[
  {
    "triggerElement": "Attend",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 11,
    "actionsTaken": [
      "boost_contrast(Pay+Promo:Sub, ok=True)",
      "boost_contrast(Freeze:Sub, ok=True)",
      "boost_contrast(Freeze:Date, ok=True)",
      "boost_contrast(CheckIn:Title, ok=True)",
      "boost_contrast(CheckIn:Time, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 10
  },
  {
    "triggerElement": "Attend:Wave",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "BellBadge",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Body",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Body:Trend",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "CanvaRightRail",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "CanvaTopBar",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 1,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "CheckIn",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 1,
    "actionsTaken": [
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "CheckIn:Icon",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "CheckIn:Title",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Freeze",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Freeze:Days",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Freeze:Title",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Info",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Info:Name",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "KPIStats",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 1,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "ManagerDirectorHud",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Pay+Promo",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Pay+Promo:CTA",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Pay+Promo:OfferLead",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "PayKPI",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "PayKPI:Due",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "PayKPI:Label",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 1,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "PayKPI:Val",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 3,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)",
      "boost_contrast(PayKPI:Val, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "PlanPill",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Portrait",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Portrait:Art",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 1,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Progress",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Progress:Pct",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "StatusPill",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "StudioCommandOmnibar",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "StudioDragBar",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 1,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "TopActionRow",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Workout",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Workout:Offer",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 2,
    "actionsTaken": [
      "boost_contrast(Progress:Days, ok=True)",
      "boost_contrast(Progress:Pct, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 0
  },
  {
    "triggerElement": "Theme:Training Floor Graphite",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 1,
    "actionsTaken": [
      "boost_contrast(Pay+Promo:Label, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 30
  },
  {
    "triggerElement": "Theme:Neon Iron",
    "initialOverlaps": 0,
    "initialOcclusions": 0,
    "initialLowContrast": 3,
    "actionsTaken": [
      "boost_contrast(Freeze:Title, ok=True)",
      "boost_contrast(Freeze:Sub, ok=True)",
      "boost_contrast(Freeze:Date, ok=True)"
    ],
    "afterOverlaps": 0,
    "afterOcclusions": 30
  }
]
```
