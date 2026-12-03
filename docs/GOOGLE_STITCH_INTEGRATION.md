# Google Stitch integration in BAD GYM

## What is included

This repository vendors selected design and utility workflows from `google-labs-code/stitch-skills` under the upstream Apache-2.0 license:

- `stitch-design`: generate/edit mobile screens from screenshots, manage design systems, and upload image/Markdown references.
- `stitch-utilities`: synthesize DESIGN.md/SITE.md, enhance prompts, and provide Stitch multi-page build-loop and design-taste workflows.

The React/React Native `stitch-build` plugin is intentionally not included. BAD GYM is a native Flutter app; Stitch output is a design reference to be translated into the existing Dart widgets, not a replacement web runtime.

## Install/activate the project plugins

The local marketplace manifest is `.agents/plugins/marketplace.json`. It exposes `./plugins/stitch-design` and `./plugins/stitch-utilities`. Open the project in a compatible Codex/agent workspace and install the available **BAD GYM Design Tools** marketplace plugins through the workspace plugin UI.

Upstream repository and instructions: https://github.com/google-labs-code/stitch-skills

## Configure Stitch MCP securely

The Stitch skills require a running Stitch MCP server. No Stitch MCP tools or authenticated Stitch project were connected in the ChatGPT session that prepared this repository patch, so screen upload/generation has not been executed.

In Antigravity or another supported agent:
1. Complete Google Stitch MCP setup: https://stitch.withgoogle.com/docs/mcp/setup/
2. Add the Stitch MCP server using the endpoint and configuration format from Google's current setup guide.
3. Store the Stitch API key only in the IDE's secure MCP configuration/secret store. Never commit the key, place it in this repository, or paste it into source files.
4. Verify the connection by listing the user's Stitch projects before uploading any reference.

## Recommended BAD GYM workflow

1. Read `.stitch/DESIGN.md` and `.stitch/prompts/member-dashboard-emerald-pearl.md`.
2. Upload `assets/material_pack/inbox/PulseVault/09_member_dashboard_reference.png` to the selected Stitch project using the `upload-to-stitch` skill. That upstream skill requires explicit confirmation of the file path, size and type before upload.
3. Review the generated screen description and suggestions.
4. Upload `.stitch/DESIGN.md` and create/apply the design system only after the design tokens are confirmed; the upstream skill has an explicit confirmation checkpoint.
5. Generate/edit the mobile screen against the supplied reference. Keep the generation prompt focused on layout/content; let the Stitch design system carry color and typography tokens.
6. Translate approved details into existing Flutter widgets and tests. Never import React code or flatten the screenshot.

## Mobbin integration status

Mobbin MCP search was attempted but refused access because the connected Mobbin plan does not include MCP access. No Mobbin results were fabricated or substituted. MCP access requires an eligible plan: https://mobbin.com/pricing


## Restored Stitch utility skills and BAD GYM scope

The utility plugin now contains the upstream `site-md`, `taste-design`, and complete `stitch-loop` skill folders, including the loop README, baton schema, site template, and example baton/site files. These files are vendored from `google-labs-code/stitch-skills` under Apache-2.0; the repository's upstream license copy is retained.

**Important project boundary:** `stitch-loop` is a multi-page **website** workflow. It writes `.stitch/next-prompt.md`, generates HTML, and expects a `site/public/` tree. BAD GYM is a native Flutter Android app. Do not run that website loop for the member dashboard, do not create a website runtime, and do not import generated React/HTML into Flutter. The skill folder is restored for completeness, not selected for this task.

For the current member dashboard, use `.stitch/DESIGN.md` and `.stitch/prompts/member-dashboard-emerald-pearl.md` with Stitch screen/design-system workflows, then translate accepted visual changes into native Dart widgets and tests. The owner-approved Emerald + Pearl design remains authoritative; generic `taste-design` guidance must not override it.

The Stitch MCP server is still not connected in this ChatGPT session, so no Stitch project listing, reference upload, or screen generation has been run. The local marketplace manifest exposes the project plugins as available for installation in a compatible workspace; activating them and authenticating Stitch MCP must be completed there.
