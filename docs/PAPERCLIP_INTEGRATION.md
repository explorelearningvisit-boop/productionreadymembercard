# Paperclip Agent Companies integration for BAD GYM

## Package

This repository contains an importable Paperclip Agent Companies package at:

`integrations/paperclip/bad-gym-engineering/`

It defines three agents (Engineering Lead, Flutter UI Engineer, Quality & Release Engineer), a Product Engineering team, the Member Intelligence Dashboard project, the active collapsed-layout/KPI repair starter task and two project-specific skills.

## Skills and provenance

The package references, rather than silently vendors, three external skills:
- Paperclip Company Creator, pinned to `629281b1e8a4bae014d682a99aa6cd790508414d` (MIT, Paperclip AI).
- Flutter Motion Engineering, pinned to `17d516b0c3a035a37f188f5abf79d0a477715110` (MIT, ariaramin).
- Flutter UI Performance Engineering, pinned to `17d516b0c3a035a37f188f5abf79d0a477715110` (MIT, ariaramin).

Two BAD GYM-specific skills are local: `flutter-dashboard-delivery` and `visual-regression-qa`. Agent `skills` frontmatter uses shortnames that resolve to local wrappers or local skill documents.

## Runtime boundary

Paperclip is a separate Node.js server and React control plane for agent orchestration. BAD GYM remains Flutter/Dart. No Paperclip server, React UI, Node runtime, WebView or Paperclip SDK is bundled into the Android APK.

This package does not start or connect a hosted Paperclip instance. To use it, install/configure Paperclip separately and import the package:

```sh
paperclipai company import --from integrations/paperclip/bad-gym-engineering
```

After import, the Paperclip administrator must connect the agents to available runtimes and grant GitHub permissions. No adapter or credential is guessed or committed.

References:
- Paperclip: https://github.com/paperclipai/paperclip
- Agent Companies: https://agentcompanies.io/specification
- Paperclip Company Creator: https://github.com/paperclipai/paperclip/blob/629281b1e8a4bae014d682a99aa6cd790508414d/.agents/skills/company-creator/SKILL.md
- Flutter skills: https://github.com/ariaramin/flutter-skills/tree/17d516b0c3a035a37f188f5abf79d0a477715110
