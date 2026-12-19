#!/usr/bin/env bash
# Protected Shared Asset Vault bidirectional sync for BAD GYM.
# Ensures the permanent external phone vault survives app uninstalls and syncs
# new Gallery-selected / Studio PNG cutouts into GitHub repo assets without duplicates.
# Usage: bash tool/sync_shared_vault.sh
set -euo pipefail

INBOX_ROOT="/sdcard/Download/BADGYM_ASSETS_INBOX"
GALLERY_STUDIO="/sdcard/Pictures/BADGYM_Studio"
REPO_VAULT="assets/material_pack/inbox/PulseVault/shared_vault"

mkdir -p \
  "$INBOX_ROOT/shared_vault" \
  "$INBOX_ROOT/gallery_selected" \
  "$INBOX_ROOT/drop_here" \
  "$INBOX_ROOT/from_chat" \
  "$INBOX_ROOT/from_github_assets" \
  "$REPO_VAULT"

existing_hashes() {
  if [ -d "assets/material_pack/inbox/PulseVault" ]; then
    find "assets/material_pack/inbox/PulseVault" -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \) -exec sha256sum {} + 2>/dev/null | awk '{print $1}'
  fi
}

KNOWN_SHAS="$(existing_hashes | sort -u)"
COPIED=0

for src_dir in \
  "$INBOX_ROOT/shared_vault" \
  "$INBOX_ROOT/gallery_selected" \
  "$INBOX_ROOT/drop_here" \
  "$GALLERY_STUDIO"; do
  [ -d "$src_dir" ] || continue
  while IFS= read -r -d '' f; do
    sha="$(sha256sum "$f" | awk '{print $1}')"
    if ! printf '%s\n' "$KNOWN_SHAS" | grep -qx "$sha"; then
      base="$(basename "$f" | tr ' ' '_' | tr -cd 'A-Za-z0-9._-')"
      [ -n "$base" ] || base="vault_${sha:0:12}.png"
      dest="$REPO_VAULT/$base"
      [ -e "$dest" ] && dest="$REPO_VAULT/${sha:0:8}_$base"
      cp "$f" "$dest"
      KNOWN_SHAS="$KNOWN_SHAS"$'\n'"$sha"
      COPIED=$((COPIED + 1))
    fi
  done < <(find "$src_dir" -maxdepth 2 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \) -print0 2>/dev/null)
done

# Mirror current repo PulseVault assets back into external from_github_assets
for rf in assets/material_pack/inbox/PulseVault/*; do
  [ -f "$rf" ] || continue
  cp -u "$rf" "$INBOX_ROOT/from_github_assets/" 2>/dev/null || true
done

echo "[vault-sync] Synced $COPIED new unique asset(s) into $REPO_VAULT"
echo "[vault-sync] External vault protected at: $INBOX_ROOT"
