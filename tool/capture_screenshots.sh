#!/usr/bin/env bash
# Capture headless real-pixel PNG screenshots of BAD GYM (360dp, 320dp, Studio open)
# without needing an Android KVM emulator. Inspect output in build/qa_screenshots/.
set -euo pipefail
mkdir -p build/qa_screenshots
BADGYM_CAPTURE_QA=1 flutter test test/render_qa_screenshots_test.dart --reporter expanded
ls -lh build/qa_screenshots/
