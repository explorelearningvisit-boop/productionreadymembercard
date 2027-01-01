# Swarm Task Report: `stage5_security_gate`

- **Model:** `codex:gpt-6-luna`
- **When:** `2027-01-01T08:00:28Z` (`112.78s`)
- **Mode:** `read-only`
- **Purpose / Why:** Verify b313 kIsUserEdition, loopback/token bridges, and SafeBoundsGuard enforcement
- **Changed Files (1):** docs/swarm_reports/

## Full Output

## Verdict

**b313 security posture: mixed; the edition gate and numeric clamp checks are present, but the HTTP access controls do not establish consistent loopback plus Bearer protection.**

| Control | Result | Evidence |
|---|---|---|
| `kIsUserEdition` gate for Agent Live Runtime | **PASS for the runtime itself** | Startup and forwarded-handler paths both return early for user edition. |
| `:8766` loopback and authorization | **FAIL as an end-to-end claim** | The runtime’s standalone socket binds loopback, but Studio Fleet starts a separate `anyIPv4` server on the same port and forwards `/agent/*` without authentication. |
| `:8765` loopback and Bearer | **PARTIAL** | Default bind is loopback and POSTs enforce a Bearer token for non-loopback clients. GETs have no auth check; loopback POSTs bypass the token unless an environment flag requires it. |
| A2UI `SafeBoundsGuard` behavior | **PASS for checked numeric inputs** | `applyDpEditJson` rejects non-finite/non-numeric values and clamps configured fields. The named guard is a comment/reference; the implementation is a local `safeNum` function. |

## `kIsUserEdition` and `:8766`

[`app_edition.dart`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/app_edition.dart:8) defines `kIsUserEdition` from compile-time `BADGYM_USER_EDITION`, defaulting to `false` (lines 8–11). Therefore, an ordinary build without that define is **not** treated as User Edition.

In [`agent_live_runtime.dart`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/agent_runtime/agent_live_runtime.dart:67):

- `handleExternalHttpRequest` returns `false` when `kIsUserEdition || kIsWeb` (line 68).
- `startIfSupported` returns immediately under the same condition (line 76).
- If it does start its own HTTP server, it binds `InternetAddress.loopbackIPv4` on the requested port, default `8766` (lines 52, 102–107).

**Concrete checks:** with `BADGYM_USER_EDITION=true`, the runtime startup path exits before binding and the external request handler declines requests. With the default `false`, those guards do not block Studio startup.

**Important boundary:** that loopback bind is not the only `:8766` path. [`fleet_sync_service.dart`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/services/fleet_sync_service.dart:197) starts its LAN server for `!_isUserEdition` (lines 197–202). `_startLanServer` binds `InternetAddress.anyIPv4` on port `8766` (lines 725–736); when a request path starts with `/agent/`, it calls `onAgentHttpRequest` and returns if handled (lines 740–746). The Agent Live Runtime registers that delegate at lines 81–84 and reports itself attached when Fleet already owns the port (lines 95–100).

**Finding:** the `kIsUserEdition` gate prevents the User Edition runtime from starting or handling agent requests, but Studio Edition’s Fleet server exposes the forwarded agent routes on all IPv4 interfaces. That path has no visible Bearer check in the forwarding code. So `:8766` is **not loopback-only or token-protected in the Studio/Fleet configuration**.

## `:8765` loopback and Bearer enforcement

[`tool/studio_bridge_server.py`](/data/user/0/ai.antigem/files/home/projects/bad-gym/tool/studio_bridge_server.py:75) implements `is_authorized_request`:

- Loopback is recognized as `127.0.0.1`, `::1`, `::ffff:127.0.0.1`, or `localhost` (lines 83–84).
- Non-loopback requests require auth; loopback requires auth only when `BADGYM_BRIDGE_REQUIRE_TOKEN=1` (lines 85–90).
- When auth is required, the header must start with `Bearer ` (case-insensitive), contain a nonempty token, and match the session token using `hmac.compare_digest` (lines 92–99).
- The session token is randomly generated and written with mode `0600` (lines 60–72).

The default server host is `127.0.0.1` and port is `8765` (lines 2396–2403). **That default limits network reachability to loopback.** The CLI permits overriding the host, however.

The request-method distinction matters:

- `do_POST` checks authorization before reading or processing the body and returns HTTP 401 on failure (lines 1666–1670).
- `do_GET` begins routing directly, with no call to `is_authorized_request` (starts at line 1455; for example, `/health` is served at lines 1473–1490).

**Concrete checks:** the focused Python security test passed. It asserts that loopback without a token passes when token enforcement is off; a non-loopback request without a token or with the wrong token fails; a correct Bearer token passes; and loopback without a token fails when `require_token=True`. It also runs an HTTP POST without auth and expects 401, then an authorized POST and expects success. Result: **1 test, OK**. The test is [`test_local_brain_and_security.py`](/data/user/0/ai.antigem/files/home/projects/bad-gym/tool/test_local_brain_and_security.py:141), especially assertions at lines 144–150 and HTTP checks at 166–196.

**Finding:** `:8765` is loopback-bound by default, and non-loopback **POST** access is Bearer-protected even if the host is exposed. But the code does **not** enforce Bearer tokens on GET routes, and loopback POSTs are unauthenticated by default. The focused test verifies POST behavior; it does not test unauthenticated GET behavior.

## A2UI `SafeBoundsGuard` clamp behavior

The implementation is in [`agent_live_runtime.dart`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/agent_runtime/agent_live_runtime.dart:1319), in `applyDpEditJson`. Its documentation says the guard rejects NaN/Infinity and clamps numeric ranges (lines 1319–1322). The actual implementation is the local `safeNum` function:

- `null` means “field omitted” and is accepted as no override (line 1360).
- A supplied non-number appends an invalid-value error (lines 1361–1363).
- NaN or Infinity appends a non-finite-value error (lines 1365–1368).
- Values with a min/max are clamped inclusively using `v.clamp(min, max)` (lines 1370–1372).
- If any numeric guard error was collected, the operation returns `ok: false`, status `400`, and does not proceed to update elements (lines 1433–1440).

Configured ranges include:

- `dx`, `dy`: `[-400, 400]` (lines 1376–1377)
- `scale`: `[0.35, 3.0]` (line 1378)
- `widthScale`, `heightScale`: `[0.4, 2.2]` (lines 1379–1390)
- `borderWidth` / alias `bw`: `[0, 12]` (lines 1391–1396)
- `borderRadius` / alias `r`: `[0, 999]` (lines 1397–1402)
- `frostBlur` / alias `blur`: `[0, 32]` (lines 1403–1408)
- `opacity` / aliases `op`, `alpha`, and `glassOpacity`: `[0.05, 1.0]` (lines 1411–1421)

There are also numeric fields checked for type and finiteness but **not range-clamped**: `shadowBlur`, `rotationDeg`, `fontSizeDelta`, `letterSpacingDelta`, and `textFxStyle` (lines 1409–1431). They accept any finite numeric value, so the guard does not bound those fields.

The b312 widget test includes these concrete assertions in [`vision_and_self_evolution_test.dart`](/data/user/0/ai.antigem/files/home/projects/bad-gym/test/vision_and_self_evolution_test.dart:949):

- `dx: NaN` → `ok == false`, status `400` (lines 950–955).
- `dx: 9999`, `widthScale: 9`, `borderWidth: 48` → success with stored values `400`, `2.2`, and `12` (lines 957–968).

Those are **source-level test expectations**. I did not run Flutter tests for this audit; the focused Python bridge security test was the only test run.
