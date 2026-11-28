#!/usr/bin/env bash
# Installs the Night Owl theme for the ttt editor.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
THEME_NAME="nightowl"
THEME_SRC="$SCRIPT_DIR/themes/$THEME_NAME.json"

CONFIG_DIR="${TTT_CONFIG_DIR:-$HOME/.config/ttt}"
SETTINGS_FILE=""
ACTIVATE=1
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Installs the Night Owl theme into the ttt configuration directory and makes
it the active theme.

Options:
  --config-dir DIR   ttt config directory (default: $TTT_CONFIG_DIR or ~/.config/ttt)
  --settings FILE    settings.json to edit (default: <config-dir>/settings.json)
  --no-activate      Install the theme but do not change the active theme
  --dry-run          Show what would be done without writing anything
  -h, --help         Show this help

Environment:
  TTT_CONFIG_DIR     Overrides the ttt config directory, same as ttt itself.
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

info() {
  printf '%s\n' "$*"
}

warn() {
  printf 'warning: %s\n' "$*" >&2
}

run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run]'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

backup_path() {
  base="$1.bak.$STAMP"
  candidate="$base"
  n=1
  while [ -e "$candidate" ]; do
    candidate="$base.$n"
    n=$((n + 1))
  done
  printf '%s\n' "$candidate"
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --config-dir)
      [ "$#" -ge 2 ] || die "--config-dir requires a value"
      CONFIG_DIR="$2"
      shift 2
      ;;
    --settings)
      [ "$#" -ge 2 ] || die "--settings requires a value"
      SETTINGS_FILE="$2"
      shift 2
      ;;
    --no-activate)
      ACTIVATE=0
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      die "unknown option: $1 (try --help)"
      ;;
  esac
done

[ -n "$CONFIG_DIR" ] || die "the config directory is empty"
[ -f "$THEME_SRC" ] || die "theme file not found: $THEME_SRC"
command -v python3 >/dev/null 2>&1 || die "python3 is required"

if [ -z "$SETTINGS_FILE" ]; then
  SETTINGS_FILE="$CONFIG_DIR/settings.json"
fi

THEME_DIR="$CONFIG_DIR/themes"
THEME_DEST="$THEME_DIR/$THEME_NAME.json"
STATE_FILE="$CONFIG_DIR/.ttt-nightowl-theme.json"
STAMP="$(date +%Y%m%d-%H%M%S)"

python3 - "$THEME_SRC" <<'PY'
import json
import sys

path = sys.argv[1]
try:
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
except json.JSONDecodeError as exc:
    raise SystemExit(f"error: {path} is not valid JSON: {exc}")
if not isinstance(data, dict):
    raise SystemExit(f"error: {path}: theme must be a JSON object")
PY
info "Theme source : $THEME_SRC"
info "Config dir   : $CONFIG_DIR"
info "Theme target : $THEME_DEST"
info "Settings     : $SETTINGS_FILE"

if command -v ttt >/dev/null 2>&1; then
  info "ttt version  : $(ttt --version 2>/dev/null | head -n 1)"
else
  warn "ttt was not found in PATH; installing the files anyway"
fi

if [ "$ACTIVATE" -eq 1 ] && [ -f "$SETTINGS_FILE" ]; then
  python3 - "$SETTINGS_FILE" <<'PY'
import json
import sys

path = sys.argv[1]
try:
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
except json.JSONDecodeError as exc:
    raise SystemExit(f"error: {path} is not valid JSON: {exc}")
if not isinstance(data, dict):
    raise SystemExit(f"error: {path} must contain a JSON object")
PY
fi

run mkdir -p "$THEME_DIR"

if [ -f "$THEME_DEST" ]; then
  if cmp -s "$THEME_SRC" "$THEME_DEST"; then
    info "Theme file is already up to date"
  else
    THEME_BACKUP="$(backup_path "$THEME_DEST")"
    info "Backing up the previous theme to $THEME_BACKUP"
    run cp -p "$THEME_DEST" "$THEME_BACKUP"
    run cp "$THEME_SRC" "$THEME_DEST"
  fi
else
  run cp "$THEME_SRC" "$THEME_DEST"
fi

if [ "$ACTIVATE" -eq 0 ]; then
  info "Skipping activation (--no-activate)"
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Dry run complete; no changes were written."
  else
    info "Done. Select '$THEME_NAME' in Options > Theme when you want to use it."
  fi
  exit 0
fi

if [ -f "$SETTINGS_FILE" ]; then
  SETTINGS_BACKUP="$(backup_path "$SETTINGS_FILE")"
  info "Backing up settings to $SETTINGS_BACKUP"
  run cp -p "$SETTINGS_FILE" "$SETTINGS_BACKUP"
else
  info "No settings.json yet; one will be created"
fi

python3 - "$SETTINGS_FILE" "$THEME_NAME" "$STATE_FILE" "$DRY_RUN" <<'PY'
import json
import os
import re
import sys
from datetime import datetime, timezone

settings_path, theme, state_path, dry_run_arg = sys.argv[1:5]
dry_run = dry_run_arg == "1"

write_path = os.path.realpath(settings_path) if os.path.exists(settings_path) else settings_path

if os.path.exists(write_path):
    with open(write_path, encoding="utf-8") as handle:
        text = handle.read()
else:
    text = "{\n}\n"

if not text.strip():
    text = "{\n}\n"

try:
    settings = json.loads(text)
except json.JSONDecodeError as exc:
    raise SystemExit(f"error: {settings_path} is not valid JSON: {exc}")

if not isinstance(settings, dict):
    raise SystemExit(f"error: {settings_path} must contain a JSON object")

previous = settings.get("theme")

# Keep the original previous theme when reinstalling over an active install.
if settings.get("theme") == theme and os.path.exists(state_path):
    try:
        with open(state_path, encoding="utf-8") as handle:
            old_state = json.load(handle)
        if isinstance(old_state, dict) and old_state.get("theme") == theme:
            previous = old_state.get("previousTheme", previous)
    except (OSError, json.JSONDecodeError):
        pass

if previous == theme:
    previous = None

pattern = re.compile(r'("theme"\s*:\s*)"(?:[^"\\]|\\.)*"')
patched, replacements = pattern.subn(
    lambda match: match.group(1) + json.dumps(theme),
    text,
    count=1,
)

if replacements == 0:
    brace = patched.find("{")
    if brace < 0:
        raise SystemExit(f"error: {settings_path} has no opening brace")
    remainder = patched[brace + 1 :].lstrip()
    comma = "" if remainder.startswith("}") else ","
    patched = (
        patched[: brace + 1]
        + '\n  "theme": '
        + json.dumps(theme)
        + comma
        + patched[brace + 1 :]
    )

try:
    parsed = json.loads(patched)
except json.JSONDecodeError:
    parsed = None

# Fall back to a normalized rewrite if formatting-preserving patching failed.
if not isinstance(parsed, dict) or parsed.get("theme") != theme:
    settings["theme"] = theme
    patched = json.dumps(settings, indent=2, ensure_ascii=False) + "\n"

print(f'Theme: {previous or "(none)"} -> {theme}')

if dry_run:
    print(f'[dry-run] would write {settings_path} and {state_path}')
    raise SystemExit(0)

os.makedirs(os.path.dirname(write_path), exist_ok=True)
tmp_path = write_path + ".tmp"
with open(tmp_path, "w", encoding="utf-8") as handle:
    handle.write(patched)
os.replace(tmp_path, write_path)

os.makedirs(os.path.dirname(state_path), exist_ok=True)
state = {
    "theme": theme,
    "previousTheme": previous,
    "settingsFile": settings_path,
    "installedAt": datetime.now(timezone.utc).isoformat(),
}
with open(state_path, "w", encoding="utf-8") as handle:
    json.dump(state, handle, indent=2)
    handle.write("\n")
PY

if [ "$DRY_RUN" -eq 1 ]; then
  info "Dry run complete; no changes were written."
else
  info "Night Owl is now the active ttt theme."
  info "Start ttt, or switch to '$THEME_NAME' with Options > Theme."
fi
