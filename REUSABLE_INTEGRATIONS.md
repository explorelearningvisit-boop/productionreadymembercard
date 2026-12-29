# Reusable Integrations

Only the following patterns are approved for reuse in VoiceNet:

1. **CI conventions:** checkout, Java 17 setup, Gradle caching, SHA-256
   reporting and `actions/upload-artifact@v4`. VoiceNet uses these patterns in
   its own workflow and does not extend BAD GYM build jobs.
2. **Codespaces environment:** Java 17, Android SDK, Python 3 and Gradle are
   already declared by the devcontainer. VoiceNet remains buildable without
   importing BAD GYM Flutter dependencies.
3. **Least-privilege token handling:** existing scripts use environment
   references and redact values. The VoiceNet gateway follows the same rule:
   `VOICENET_GATEWAY_TOKEN` is read from the environment and never committed.
4. **SQLite queue/health pattern:** the workstation server demonstrates a
   persistent queue and health endpoint. VoiceNet has a smaller, standalone
   gateway implementation rather than importing that server.
5. **Read-only MCP diagnostics:** `badgym_project_mcp.py` can later be extended
   with VoiceNet build status, but VoiceNet does not depend on an MCP server at
   runtime.
6. **Manual phone QA bridge:** phone-remote/Tailscale can be used later for
   explicit APK install and screenshots. It is not invoked automatically by
   the VoiceNet build.

## Explicitly not reused

BAD GYM UI/source, application IDs, Flutter packages, member data, design
assets, phone APK cleanup policy, and production workflows are not imported or
modified by VoiceNet.
