#!/usr/bin/env bash
# Interactive/Cloud helper to link Firebase for com.badgym.bad_gym_member_intelligence
# without ever storing credentials in Git.
set -euo pipefail

APP_ID="com.badgym.bad_gym_member_intelligence"
echo "=== BAD GYM Firebase + Test Lab Cloud Setup ==="
echo "Android package ID: $APP_ID"
echo ""

if ! command -v firebase >/dev/null 2>&1; then
  echo "firebase CLI not found. Install via: bash scripts/install-ai-tools.sh" >&2
  exit 1
fi

echo "1) Verifying Firebase authentication (OAuth, zero passwords stored in repo)..."
if ! firebase projects:list >/dev/null 2>&1; then
  echo "Run: firebase login --no-localhost"
  firebase login --no-localhost
fi

echo ""
echo "2) Available Firebase projects:"
firebase projects:list || true

echo ""
echo "3) Add these secrets under GitHub -> Settings -> Secrets and variables -> Actions (and Codespaces):"
echo "   - GCP_PROJECT_ID           (your Google Cloud / Firebase project ID)"
echo "   - GCP_SERVICE_ACCOUNT_JSON (Service Account JSON with Test Lab + Tool Results roles)"
echo "   - FIREBASE_APP_ID          (Android App ID from Firebase Console -> Project Settings for $APP_ID)"
echo "   - FIREBASE_TOKEN           (from 'firebase login:ci' on an authenticated workstation)"
echo "   - TS_AUTH_KEY              (Tailscale reusable auth key for Codespaces <-> Android phone bridge)"
echo "   - OPENROUTER_API_KEY       (optional OpenRouter key for OpenCode/Studio Bridge cloud models)"
