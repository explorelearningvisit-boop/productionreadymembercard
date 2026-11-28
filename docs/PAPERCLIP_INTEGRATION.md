# Paperclip integration for BAD GYM

Paperclip (https://github.com/paperclipai/paperclip) is an MIT-licensed Node.js/React control plane for organizing agents, tasks, projects, skills, budgets and approvals. It is not a Flutter SDK or Android UI library.

This repository includes an importable Agent Companies package at `integrations/paperclip/bad-gym-engineering/`. It defines an Engineering Lead, Flutter UI Engineer, Quality & Release Engineer, project, screenshot-repair task and two project-specific skills. The Paperclip company-creator reference is pinned to upstream commit `629281b1e8a4bae014d682a99aa6cd790508414d`, with MIT attribution.

## Runtime boundary

- Paperclip runs separately as a development/work orchestration service.
- BAD GYM remains Flutter/Dart. No Node, React, WebView or Paperclip server is bundled in the Android APK.
- An external Paperclip instance can import this package and attach the agents to its available runtimes.
- This repository package does not create or connect a hosted Paperclip instance. Runtime adapters, GitHub permissions and budget policies must be configured in that instance; no credentials are committed.

## Import

On a machine with the Paperclip CLI and a configured instance:

```sh
npx paperclipai company import --from integrations/paperclip/bad-gym-engineering
```

Paperclip source: https://github.com/paperclipai/paperclip  
Agent Companies specification: https://agentcompanies.io/specification
