#!/usr/bin/env bash
# Removes the Night Owl theme from the ttt configuration directory.
set -euo pipefail

THEME_NAME="nightowl"

CONFIG_DIR="${TTT_CONFIG_DIR:-$HOME/.config/ttt}"
SETTINGS_FILE=""
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: ./uninstall.sh [options]

Removes the Night Owl theme and restores the theme that was active before
install.sh was run (or ttt's default-dark theme when that is unknown).

Options:
  --config-dir DIR   ttt config directory (default: $TTT_CONFIG_DIR or ~/.config/ttt)
  --settings FILE    settings.json to edit (default: <config-dir>/settings.json)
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
command -v python3 >/dev/null 2>&1 || die "python3 is required"

if [ -z "$SETTINGS_FILE" ]; then
  SETTINGS_FILE="$CONFIG_DIR/settings.json"
fi

THEME_DEST="$CONFIG_DIR/themes/$THEME_NAME.json"
STATE_FILE="$CONFIG_DIR/.ttt-nightowl-theme.json"
STAMP="$(date +%Y%m%d-%H%M%S)"

info "Config dir   : $CONFIG_DIR"
info "Theme target : $THEME_DEST"
info "Settings     : $SETTINGS_FILE"

if [ -f "$STATE_FILE" ] || [ -f "$THEME_DEST" ]; then
  if [ -f "$SETTINGS_FILE" ]; then
    SETTINGS_BACKUP="$(backup_path "$SETTINGS_FILE")"
    info "Backing up settings to $SETTINGS_BACKUP"
    run cp -p "$SETTINGS_FILE" "$SETTINGS_BACKUP"
  fi

  python3 - "$SETTINGS_FILE" "$THEME_NAME" "$STATE_FILE" "$DRY_RUN" <<'PY'
import json
import os
import re
import sys

settings_path, theme, state_path, dry_run_arg = sys.argv[1:5]
dry_run = dry_run_arg == "1"
fallback_theme = "default-dark"

previous = None
if os.path.exists(state_path):
    try:
        with open(state_path, encoding="utf-8") as handle:
            state = json.load(handle)
        if isinstance(state, dict):
            previous = state.get("previousTheme")
    except (OSError, json.JSONDecodeError):
        previous = None

if not os.path.exists(settings_path):
    print("No settings.json; nothing to restore")
    raise SystemExit(0)

write_path = os.path.realpath(settings_path)
with open(write_path, encoding="utf-8") as handle:
    text = handle.read()

try:
    settings = json.loads(text)
except json.JSONDecodeError as exc:
    raise SystemExit(f"error: {settings_path} is not valid JSON: {exc}")

if not isinstance(settings, dict):
    raise SystemExit(f"error: {settings_path} must contain a JSON object")

current = settings.get("theme")
if current != theme:
    print(f'Current theme is {current or "(none)"}; leaving settings unchanged')
    raise SystemExit(0)

restore = previous or fallback_theme
if restore == theme:
    restore = fallback_theme
settings["theme"] = restore

pattern = re.compile(r'("theme"\s*:\s*)"(?:[^"\\]|\\.)*"')
patched, replacements = pattern.subn(
    lambda match: match.group(1) + json.dumps(restore),
    text,
    count=1,
)

try:
    parsed = json.loads(patched) if replacements else None
except json.JSONDecodeError:
    parsed = None

if not isinstance(parsed, dict) or parsed.get("theme") != restore:
    patched = json.dumps(settings, indent=2, ensure_ascii=False) + "\n"

print(f"Theme: {theme} -> {restore}")

if dry_run:
    print(f"[dry-run] would write {settings_path}")
    raise SystemExit(0)

tmp_path = write_path + ".tmp"
with open(tmp_path, "w", encoding="utf-8") as handle:
    handle.write(patched)
os.replace(tmp_path, write_path)
PY

  if [ -f "$THEME_DEST" ]; then
    info "Removing theme file"
    run rm -f "$THEME_DEST"
  fi

  if [ -f "$STATE_FILE" ]; then
    run rm -f "$STATE_FILE"
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    info "Dry run complete; no changes were written."
  else
    info "Night Owl has been uninstalled."
  fi
else
  info "Night Owl does not appear to be installed in this config directory."
fi
