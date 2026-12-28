#!/usr/bin/env bash
# Comprehensive readiness check for the Universal Cloud AI Development Workstation.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="/opt/workstation-venv/bin:${FLUTTER_HOME:-/opt/flutter}/bin:${ANDROID_SDK_ROOT:-/opt/android-sdk}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT:-/opt/android-sdk}/platform-tools:/opt/gradle/bin:/opt/kotlin/bin:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

echo "=== BAD GYM Cloud Workstation Doctor ==="
printf 'Host: %s | Arch: %s | Cores: %s\n' "$(hostname)" "$(uname -m)" "$(nproc 2>/dev/null || echo '?')"

check_bin() {
  local label="$1"
  local bin="$2"
  local ver_cmd="${3:-}"
  if command -v "$bin" >/dev/null 2>&1; then
    local out="installed"
    if [ -n "$ver_cmd" ]; then
      out="$(eval "$ver_cmd" 2>/dev/null | head -n 1 || echo installed)"
    fi
    printf '  [OK]   %-18s %s (%s)\n' "$label" "$(command -v "$bin")" "$out"
  else
    printf '  [MISS] %-18s not found\n' "$label"
  fi
}

echo "--- Core & VCS ---"
check_bin "git" "git" "git --version"
check_bin "gh CLI" "gh" "gh --version"
check_bin "docker" "docker" "docker --version"
check_bin "sshd" "sshd" "true"
check_bin "tailscale" "tailscale" "tailscale version"

echo "--- Mobile & JVM ---"
check_bin "java" "java" "java -version 2>&1"
check_bin "kotlinc" "kotlinc" "kotlinc -version 2>&1"
check_bin "gradle" "gradle" "gradle --version | grep Gradle"
check_bin "flutter" "flutter" "flutter --version"
check_bin "dart" "dart" "dart --version"
check_bin "sdkmanager" "sdkmanager" "sdkmanager --version"
check_bin "adb" "adb" "adb --version"

echo "--- Web & Python ---"
check_bin "node" "node" "node -v"
check_bin "npm" "npm" "npm -v"
check_bin "pnpm" "pnpm" "pnpm -v"
check_bin "eslint" "eslint" "eslint -v"
check_bin "prettier" "prettier" "prettier -v"
check_bin "vite" "vite" "vite --version"
check_bin "playwright" "playwright" "playwright --version"
check_bin "python3" "python3" "python3 --version"
if python3 -c "import fastapi, django, pytest" >/dev/null 2>&1; then
  echo "  [OK]   py-web-stack       fastapi + django + pytest ready"
else
  echo "  [MISS] py-web-stack       run .devcontainer/setup.sh"
fi

echo "--- Media & Databases ---"
check_bin "ffmpeg" "ffmpeg" "ffmpeg -version | head -n 1"
check_bin "imagemagick" "convert" "convert -version | head -n 1"
check_bin "ghostscript" "gs" "gs --version"
check_bin "librsvg" "rsvg-convert" "rsvg-convert --version"
check_bin "optipng" "optipng" "optipng --version | head -n 1"
check_bin "pngquant" "pngquant" "pngquant --version"
check_bin "webp" "cwebp" "cwebp -version"
check_bin "fzf" "fzf" "fzf --version"
check_bin "sqlite3" "sqlite3" "sqlite3 --version"
check_bin "psql" "psql" "psql --version"
check_bin "mongosh" "mongosh" "mongosh --version"

echo "--- AI Agents & Workstation ---"
check_bin "antigem" "antigem" "antigem --version"
check_bin "agy" "agy" "agy --version"
check_bin "codex" "codex" "codex --version"
check_bin "opencode" "opencode" "opencode --version"
check_bin "claude" "claude" "claude --version"
check_bin "gemini" "gemini" "gemini --version"

echo "--- Key Env & Services (Redacted) ---"
for key in OPENROUTER_API_KEY OPENAI_API_KEY ANTHROPIC_API_KEY GEMINI_API_KEY WORKSTATION_TOKEN TS_AUTH_KEY TAILSCALE_AUTHKEY; do
  if [ -n "${!key:-}" ]; then
    echo "  [SET]  $key"
  else
    echo "  [UNSET] $key"
  fi
done

if pgrep -f "monitoring/workstation_server.py" >/dev/null 2>&1; then
  echo "  [RUN]  workstation_server.py (:8787)"
else
  echo "  [STOP] workstation_server.py (:8787)"
fi
if python3 "$ROOT/mcp/badgym_project_mcp.py" --self-test >/dev/null 2>&1; then
  echo "  [OK]   badgym_project_mcp.py self-test passed"
else
  echo "  [FAIL] badgym_project_mcp.py self-test failed"
fi
