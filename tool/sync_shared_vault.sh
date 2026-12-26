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

# Pull newest valid user design JSON from MediaStore/Downloads into assets/owner_snapshot_spec.json
# and rewrite local image paths to bundled PulseVault/shared_vault assets cleanly.
python3 - <<'PY' || true
import glob, json, os, shutil

vault_dir = "assets/material_pack/inbox/PulseVault/shared_vault"
os.makedirs(vault_dir, exist_ok=True)
candidates = sorted(
    glob.glob("/sdcard/Download/BADGYM_STUDIO_SPEC*.json")
    + glob.glob("/sdcard/Download/BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY/LATEST_DESIGN_SPEC*.json"),
    key=lambda p: os.path.getmtime(p),
    reverse=True,
)
chosen = None
chosen_data = None
for p in candidates:
    try:
        with open(p, "r", encoding="utf-8") as f:
            d = json.load(f)
        if isinstance(d, dict) and (d.get("elements") or d.get("shapes") or d.get("customThemes")):
            if d.get("elements"):
                chosen = p
                chosen_data = d
                break
            elif chosen_data is None:
                chosen = p
                chosen_data = d
    except Exception:
        continue

if chosen_data is not None:
    def rewrite_src(src):
        if not isinstance(src, str) or not src or src.startswith("assets/"):
            return src
        base = os.path.basename(src)
        for search_dir in [
            "/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault",
            "/sdcard/Download/BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY/assets",
            "/sdcard/Pictures/BADGYM_Studio",
        ]:
            cand = os.path.join(search_dir, base)
            if os.path.isfile(cand):
                dst = os.path.join(vault_dir, base)
                if not os.path.exists(dst):
                    shutil.copy2(cand, dst)
                return f"{vault_dir}/{base}"
        return src

    for el in (chosen_data.get("elements") or {}).values():
        if isinstance(el, dict):
            for k in ("imageSource", "bgImageSource"):
                if el.get(k):
                    el[k] = rewrite_src(el[k])
            for layer in el.get("extraImages") or []:
                if isinstance(layer, dict) and layer.get("source"):
                    layer["source"] = rewrite_src(layer["source"])
    with open("assets/owner_snapshot_spec.json", "w", encoding="utf-8") as out:
        json.dump(chosen_data, out, indent=2)
    print(f"[vault-sync] Snapshotted {os.path.basename(chosen)} -> assets/owner_snapshot_spec.json")
PY

echo "[vault-sync] Synced $COPIED new unique asset(s) into $REPO_VAULT"
echo "[vault-sync] External vault protected at: $INBOX_ROOT"
