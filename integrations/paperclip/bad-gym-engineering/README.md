# BAD GYM Product Engineering

An importable Paperclip Agent Companies package for engineering and validating the BAD GYM Flutter Android Member Intelligence dashboard.

## Workflow

The owner submits a product request or starter task. The Engineering Lead scopes acceptance criteria and assigns implementation to the Flutter UI Engineer. The engineer changes the native Flutter app and adds focused tests. Quality & Release independently checks the exact commit: format, analyzer, responsive geometry, accessibility, full widget tests, ARM64 artifact and signature metadata. The owner receives the commit, workflow run, APK and any physical-device validation still outstanding.

This is a **pipeline**: Owner → Engineering Lead → Flutter UI Engineer → Quality & Release → Owner. A failed QA handoff returns to the Flutter UI Engineer with the failing evidence.

## Agent roster

| Agent | Reports to | Main responsibility |
|---|---|---|
| Engineering Lead | Owner / external direction | Scope work, preserve design rules, coordinate implementation and review |
| Flutter UI Engineer | Engineering Lead | Native Flutter implementation, assets and widget regressions |
| Quality & Release Engineer | Engineering Lead | Independent responsive QA, test, ARM64 build and APK verification |

## Skills

**Local project skills**
- `flutter-dashboard-delivery` — native Flutter changes, PulseVault asset rules and delivery gates.
- `visual-regression-qa` — viewport geometry, KPI legibility, hit areas and release evidence.

**Pinned external skill references**
- `company-creator` — Paperclip Agent Companies structure, interview and import conventions.
- `flutter-motion-engineering` — gesture, animation lifecycle, 3D transforms and reduced motion.
- `flutter-ui-performance-engineering` — frame-pipeline, low-end rendering and profiling criteria.

External skill content is referenced by immutable commit and is not silently copied into this package.

## Included project

- `projects/member-intelligence-dashboard/PROJECT.md`
- `projects/member-intelligence-dashboard/tasks/fix-dashboard-collapsed-layout/TASK.md`
- `teams/product-engineering/TEAM.md`

## Product guardrails

- Read root `AGENTS.md`, `DESIGN.md`, the Emerald + Pearl visual spec and asset originality policy before changing UI.
- Flutter/Dart only in the Android application; Paperclip's Node/React control plane remains external.
- Preserve the 360dp composition; check 320/360/390dp and compact heights.
- Use original PulseVault source art unchanged. Do not make duplicate, recolored or fake-8K variants.
- Keep sample attendance, payment, analytics and unverified campaign offers explicitly Demo.
- KPI cards have one module-navigation action. Sponsor creatives are informational and appear with the relevant module data.
- Do not change app identity, production signing, Firebase secrets or live member data.

## Getting started

On a separately installed and configured Paperclip instance, import the package from the BAD GYM repository:

```sh
paperclipai company import --from integrations/paperclip/bad-gym-engineering
```

Then connect the imported agents to runtimes and GitHub permissions available in that Paperclip instance. This package intentionally omits provider adapters and credentials because none were specified or connected.

## References

- BAD GYM repository: https://github.com/explorelearningvisit-boop/productionreadymembercard
- Paperclip (MIT): https://github.com/paperclipai/paperclip
- Agent Companies specification: https://agentcompanies.io/specification
- Paperclip company-creator source: https://github.com/paperclipai/paperclip/blob/629281b1e8a4bae014d682a99aa6cd790508414d/.agents/skills/company-creator/SKILL.md
- Flutter Motion Engineering: https://github.com/ariaramin/flutter-skills/blob/17d516b0c3a035a37f188f5abf79d0a477715110/skills/flutter-motion-engineering/SKILL.md
- Flutter UI Performance Engineering: https://github.com/ariaramin/flutter-skills/blob/17d516b0c3a035a37f188f5abf79d0a477715110/skills/flutter-ui-performance-engineering/SKILL.md
