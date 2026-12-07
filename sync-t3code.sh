#!/usr/bin/env bash
# Copy the live T3 Code setup back into this repo (then review and commit).
#
# Copies: settings.json (models, favorites, theme, providers), client-settings.json (UI prefs),
# keybindings.json and custom themes. Strips what only fits this Mac or this person: binary paths,
# microphone device IDs, onboarding flags and window position. Never touches secrets/, the
# databases or logs in ~/.t3/userdata.
set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
SRC="${T3CODE_HOME:-$HOME/.t3}/userdata"
DST="$DOTFILES/t3code"
mkdir -p "$DST/themes"

python3 -I - "$SRC" "$DST" <<'PY'
import json, os, sys
src, dst = sys.argv[1:3]
# Keys that only make sense on one machine or for one person.
DROP = {
    "settings.json": ["deviceOnboardingCompleted"],
    "client-settings.json": ["onboardingCompletedAt", "voiceMicrophone", "voiceMicrophones", "browserProfiles"],
}
for name, drop in DROP.items():
    path = os.path.join(src, name)
    if not os.path.exists(path):
        continue
    data = json.load(open(path))
    for key in drop:
        data.pop(key, None)
    for inst in data.get("providerInstances", {}).values():
        cfg = inst.get("config", {})
        cfg.pop("binaryPath", None)  # absolute path into this user's home
        if not cfg:
            inst.pop("config", None)
    with open(os.path.join(dst, name), "w") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")
PY

cp -f "$SRC/keybindings.json" "$DST/keybindings.json"
rsync -a --delete --exclude '.*' "$SRC/themes/" "$DST/themes/"
echo "Copied T3 Code config into $DST"
