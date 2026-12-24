# BAD GYM full product and Studio redesign plan

Updated: 2026-12-24  
Active branch: `grok/purple-neon-member-dashboard`

## Product direction

- **Product:** a gym member intelligence app for members to understand their
  membership, payment state, attendance, training and body progress at a glance.
- **Character:** athletic, composed, precise.
- **World:** a well-run training floor: graphite equipment, chalk, brushed metal,
  and one clear electric-lime signal for the active state.
- **Rich moments:** the member pass and one contextual training/progress visual;
  campaign art stays within its own offer card.
- **Signature:** a narrow lime activity trace connecting attendance, workouts
  and recovery without turning the whole screen into a glow effect.

## Working rules

1. App actions and Studio actions must have a visible result, a reversible path
   where appropriate, and a persisted result when the UI says it is saved.
2. Each selected object owns its own hit target, geometry, z-order and image
   transforms. A neighboring overflow image must never steal its selection.
3. Dashboard content is the primary layer. Floating Studio UI may not intercept
   unrelated canvas gestures, drift into another region or obscure the selected
   object's inspector.
4. Color, typography, spacing, radius, borders, shadow, material and motion use
   shared tokens. Theme presets may change tokens and registered art; they may
   not silently move an asset to another component or enable unrelated motion.
5. All motion has a named owner, scope, trigger, duration/curve, reduced-motion
   behavior and registry entry. Continuous decorative loops stop when hidden or
   backgrounded. Blur and large animated paint areas stay bounded.
6. Never report source wiring as working behavior. Registry status must point to
   a focused regression assertion or an actual Android interaction record.
7. Keep device storage to one latest QA APK plus checksum/build info. Build on
   GitHub Actions; never install build toolchains or Gradle caches on the phone.

## Prioritized phases

### P0 — Establish truthful state and safe releases

- Reconcile current build/version, tool registry, motion registry, screenshots
  and design snapshot dates after each release.
- Verify package install status before uninstalling anything. The existing
  installer currently removes the prior app before an install attempt and
  streams from a host pipe; it can reach `INSTALL_FAILED_USER_RESTRICTED` and
  leave the app absent. Repair this path to stage to `/data/local/tmp`, check
  install policy and verify `dumpsys package` before reporting success.
- Keep one active device bridge record. Distinguish Shizuku availability from
  ADB transport availability and from permission to install.

### P1 — Visual system and dashboard composition

- Apply the direction above to the dashboard chrome: graphite neutral ramp,
  chalk text hierarchy, restrained lime active state, semantic colors only for
  meaning. Keep campaign art and plan-specific rich moments within their cards.
- Establish shared type, spacing, radius, outline, shadow, focus and hit-target
  tokens; remove one-off values where the screen has drifted.
- Fix clipping, overlap, unbalanced alignment, low contrast and cramped content
  at 320/360/390 dp and 560/600/700/800 dp usable heights.
- Reduce competing gradients, glows and heavy type. Make payment/member state
  win visual priority over ads and secondary actions.
- Preserve module/navigation order and real behavior while changing visuals.

### P2 — Studio canvas input and selection

- Audit pointer routing for every dashboard slot, overflow art and front layer.
- Separate tap-to-select, preview interactions and edit-mode drag. Use exact
  measured hit bounds before overflow fallback bounds.
- Make selected image layers independently draggable, pinch-scalable,
  corner-resizable, rotatable and crop-adjustable with visible handles and
  suitable touch targets. Keep selection stable while dragging.
- Support multi-select, lock/unlock, hide/show, duplicate, delete, undo/redo,
  and explicit bring-forward/send-back controls. Keep z-order stable in JSON.
- Ensure keyboard, system back, accessibility semantics and pointer cancel do
  not strand the editor in a gesture or selection state.

### P3 — Studio inspector and asset workflow

- Keep the phone toolbar as one horizontal rail and show context properties for
  the selected object in a predictable dock. Avoid toolbar/background hit-test
  overlap and preserve vertical canvas scrolling outside interactive controls.
- Group controls by Layout, Image, Type, Fill, Border, Shadow, Motion and
  Actions. Display current values and reset only the selected property/group.
- Asset library: searchable, category/folder filtered, lazy grid and horizontal
  strip; loading/empty/error states; counts from actual available items.
- Drag/tap an asset to a valid named target, preview the destination, replace or
  add a layer, remove, and undo. Gallery permission denial and large collections
  must have visible recovery states.
- Crop tools expose fit/fill, aspect presets, free crop, pan/zoom and rotation;
  ensure edits target the image pixels/layer, not parent component geometry.

### P4 — Theme and motion ecosystem

- Theme model is a complete palette/material/layout preset, not a background
  color only. Each theme records source reference, tokens, eligible component
  targets, artwork mapping, motion defaults and supported adjustments.
- Add safe theme controls for palette, type scale, radius, material opacity,
  border, elevation, background and accent. Custom values survive switching and
  can be reset per category.
- Motion registry maps every preset to component scope and actual renderer.
  Prevent global animation assignments from leaking onto unrelated components.
- Add duration/curve and reduced-motion controls; support play/stop/preview and
  per-element visibility. Avoid expensive full-screen blur and background loops.

### P5 — Persistence, export and diagnostics

- Version the design JSON. Migrate old snapshots, validate unknown fields, and
  keep app-private image paths resolvable after restart/reinstall through the
  shared asset vault or explicit missing-asset repair UI.
- Save/reopen checkpoints, compare against last saved state, export a manifest
  with theme/layers/assets/motion/tool state and a human-readable changelog.
- Add an in-app diagnostics view showing active theme, selected layer, source
  image, dimensions, crop/scale, z-order, animation and persistence status.
- Theme and asset export never claim to include phone-only assets unless those
  files are actually in the exported package.

### P6 — Verification and release gates

- Per phase: format, analyze and focused behavior tests; full CI tests and ARM64
  QA APK after integrated changes.
- Automated matrix: 320/360/390 dp and short/regular heights; selection overlap,
  pinch/resize, z-order, undo/redo, theme application, serialization, reduced
  motion and asset loading states.
- Physical Android: cold launch, five up/down scrolls, hit-target taps, image
  select/drag/pinch/crop, z-order changes, asset add/remove, undo/redo, save and
  reopen, background/resume, reduced motion and long-session interaction.
- Performance claims require profile-mode frame timing on the actual device.
  CI/widget tests prove behavior, not frame pacing or touch precision.
- Publish/install only after CI passes. Preserve APK, checksum and BUILD_INFO;
  verify package/version code and capture a live screenshot before calling the
  release device-verified.

## Current evidence and first actions

- b239: GitHub Actions run `51626008739` passed format, analyze, widget tests,
  ARM64 build and APK signature. Firebase Test Lab steps were skipped because
  cloud credentials were unavailable.
- b239 device install: `INSTALL_FAILED_USER_RESTRICTED`; app presence was not
  verified after the installer script uninstalled the previous package. The
  package-manager restriction and current device bridge must be resolved before
  any device QA claim.
- b240 shared-style pass (`520e3fb`) adds common geometry tokens, removes the
  default blue panel glow, softens default button weights and passed CI run
  `51631251374`.
- b241 source repairs installer staging: copy the staged APK through Shizuku to
  `/data/local/tmp`, attempt an in-place update first, uninstall only on an
  explicit signing mismatch, and stop on user/policy rejection. GitHub Actions
  run `51635283592` passed analysis, full widget tests, ARM64 build and APK
  signature check. Firebase Test Lab was skipped for missing cloud credentials.
- b242 adds the Training Floor Graphite preset (graphite surfaces, chalk text,
  a single electric-lime active color, flat text and low glow) and one-time
  migration for existing default themes. Explicitly selected custom themes are
  preserved. Focused palette/serialization regression coverage is added. GitHub
  run `51637072970` passed formatting, analysis and widget tests; it was
  cancelled during APK build by a later source push, so it is not release
  evidence.
- b244 removes the full-workspace 8px backdrop blur from matte themes while
  preserving it for glass themes. Focused widget coverage checks both styles.
  GitHub Actions run `51641606824` passed format, analysis, full widget tests,
  optimized ARM64 build and APK signature check. APK SHA-256:
  `32235cfbc0fe804e68aa4a8888b748615997021e8a8b59a4ecd826e6ddd37a0c`.
  The QA APK is published at
  `https://github.com/explorelearningvisit-boop/productionreadymembercard/releases/tag/latest-qa`.
  Firebase Test Lab was skipped because credentials were unavailable. Physical
  install/touch checks remain unverified because this session had no ADB target
  and Shizuku was not running.
- The current terminal reports `rish: Shizuku is not running`; ADB has no
  attached device. Physical screenshots and install verification are therefore
  blocked on the phone bridge being available. Do not treat this as proof that
  the user's own app install is absent.
- Next: audit dashboard rendering on a permitted device and correct component
  hierarchy/spacing against the new direction.
- The source snapshot from 2026-12-22 contains 24 owner edits, including large
  image scale/offset values. Those values need an in-app out-of-bounds and
  overlap diagnostic; do not silently discard user-authored phone state.

## Completion definition

The redesign is complete only when all phase checkboxes are updated with
evidence, no known high-priority toolbar or dashboard defect remains, no
control is labeled verified without behavior evidence, Android touch/persistence
checks pass, and the exact shipped APK/version is recorded.
