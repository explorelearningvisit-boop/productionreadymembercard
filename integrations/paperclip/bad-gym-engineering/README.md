# BAD GYM Product Engineering

An importable Paperclip Agent Companies package for the BAD GYM Flutter Android dashboard.

## Workflow

The owner supplies a task and acceptance criteria. The Engineering Lead scopes it and assigns implementation to the Flutter UI Engineer. Quality & Release independently verifies responsive geometry, semantics, tests, ARM64 build, signature and artifact metadata. The owner receives the commit, workflow link, artifact and unresolved device checks.

## Agent roster

| Agent | Reports to | Responsibility |
|---|---|---|
| Engineering Lead | Owner / external direction | Scope, preserve product rules, coordinate handoffs |
| Flutter UI Engineer | Engineering Lead | Native Flutter implementation and focused widget tests |
| Quality & Release Engineer | Engineering Lead | Responsive QA, test/CI verification and release evidence |

## Included

- `projects/member-intelligence-dashboard/PROJECT.md`
- `projects/member-intelligence-dashboard/tasks/fix-dashboard-collapsed-layout/TASK.md`
- `skills/flutter-dashboard-delivery/SKILL.md`
- `skills/visual-regression-qa/SKILL.md`

## Guardrails

- Read root AGENTS.md, DESIGN.md, the Emerald + Pearl visual spec and the asset originality policy.
- Flutter/Dart only in the Android application; do not embed Paperclip Node/React.
- Preserve the 360dp composition; check 320/360/390dp and compact heights.
- Use PulseVault source art unchanged. Do not create fake 8K, duplicate or recolored derivatives.
- Keep sample data and unverified offers explicitly Demo.
- KPI cards have one module action; sponsor creatives are display content inside the matching module.
- Do not change app identity, signing, Firebase secrets or production data.

## Import

On a separately installed/configured Paperclip instance:

```sh
npx paperclipai company import --from integrations/paperclip/bad-gym-engineering
```

Configure available runtimes and GitHub permissions in that instance; this portable package intentionally leaves adapters and credentials unconfigured.

## References

- BAD GYM: https://github.com/explorelearningvisit-boop/productionreadymembercard
- Paperclip (MIT): https://github.com/paperclipai/paperclip
- Agent Companies: https://agentcompanies.io/specification
- Company-creator source pinned to Paperclip commit `629281b1e8a4bae014d682a99aa6cd790508414d`.
