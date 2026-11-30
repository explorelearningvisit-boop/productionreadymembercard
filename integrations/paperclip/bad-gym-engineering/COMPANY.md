---
name: BAD GYM Product Engineering
description: Governed engineering team for the existing BAD GYM Flutter Member Intelligence dashboard.
slug: bad-gym-product-engineering
schema: agentcompanies/v1
version: 1.0.0
license: MIT
authors:
  - name: BAD GYM
goals:
  - Maintain the owner-approved Emerald + Pearl Flutter dashboard.
  - Ship responsive, tested member-intelligence improvements.
  - Protect original PulseVault artwork and honest Demo-data presentation.
includes:
  - teams/product-engineering/TEAM.md
  - projects/member-intelligence-dashboard/PROJECT.md
sources:
  - kind: github-file
    repo: paperclipai/paperclip
    path: .agents/skills/company-creator/SKILL.md
    commit: 629281b1e8a4bae014d682a99aa6cd790508414d
    attribution: Paperclip AI
    license: MIT
    usage: referenced
---

The owner supplies product direction. The Engineering Lead coordinates implementation by the Flutter UI Engineer and independent verification by Quality & Release. Deliverables are focused repository commits, tests, exact CI evidence and verified QA artifacts.

BAD GYM remains a Flutter/Dart Android application. Paperclip is an external development orchestration service, not a runtime dependency of the member app.

Generated from [productionreadymembercard](https://github.com/explorelearningvisit-boop/productionreadymembercard) with the company-creator skill from [Paperclip](https://github.com/paperclipai/paperclip).
