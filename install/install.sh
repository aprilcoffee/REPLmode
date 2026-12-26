#!/usr/bin/env bash
# REPL Mode installer for macOS and Linux.
#
# Usage:
#   bash install.sh                     use REPLMode.zip (or a REPLMode folder) next to this script
#   bash install.sh path/to/REPLMode.zip
#   bash install.sh --sketchbook ~/Documents/Processing
#   bash install.sh --yes               don't ask before moving an old REPL Mode
#   bash install.sh --uninstall         remove REPL Mode (moved to a backup folder)
#
# What it does:
#   1. Finds your sketchbook from Processing's own settings (preferences.txt).
#   2. Moves any older REPL Mode out of <sketchbook>/modes into a backup folder.
#   3. Copies the new mode to <sketchbook>/modes/REPLMode.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE=""
SKETCHBOOK=""
ASSUME_YES=0
UNINSTALL=0

die()  { echo "Error: $*" >&2; exit 1; }
info() { echo "  $*"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --sketchbook) [ $# -ge 2 ] || die "--sketchbook needs a folder"; SKETCHBOOK="$2"; shift 2 ;;
    --yes|-y)     ASSUME_YES=1; shift ;;
    --uninstall)  UNINSTALL=1; shift ;;
    --help|-h)    sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)           die "unknown option $1 (try --help)" ;;
    *)            SOURCE="$1"; shift ;;
  esac
done

confirm() {
  [ "$ASSUME_YES" -eq 1 ] && return 0
  [ -t 0 ] || die "$1 Re-run with --yes to allow this."
  printf '%s [y/N] ' "$1"
  read -r answer
  case "$answer" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}

# ---------------------------------------------------------------------------
# 1. Find the sketchbook

settings_dir() {
  case "$(uname -s)" in
    Darwin) echo "$HOME/Library/Processing" ;;
    *)      echo "${XDG_CONFIG_HOME:-$HOME/.config}/processing" ;;
  esac
}

default_sketchbook() {
  case "$(uname -s)" in
    Darwin) echo "$HOME/Documents/Processing" ;;
    *)      echo "$HOME/sketchbook" ;;
  esac
}

if [ -z "$SKETCHBOOK" ]; then
  PREFS="$(settings_dir)/preferences.txt"
  if [ -f "$PREFS" ]; then
    for key in sketchbook.path.four sketchbook.path.three; do
      SKETCHBOOK="$(sed -n "s/^${key}=//p" "$PREFS" | tail -n 1)"
      [ -n "$SKETCHBOOK" ] && break
    done
  fi
  if [ -z "$SKETCHBOOK" ]; then
    SKETCHBOOK="$(default_sketchbook)"
    echo "Could not read the sketchbook location from Processing's settings."
    echo "Using the default: $SKETCHBOOK"
    echo "(If that's wrong, re-run with --sketchbook /path/to/your/sketchbook)"
  fi
fi
SKETCHBOOK="${SKETCHBOOK/#\~/$HOME}"
[ -d "$SKETCHBOOK" ] || die "sketchbook folder not found: $SKETCHBOOK
Open Processing once (so it creates it), or pass --sketchbook."
MODES="$SKETCHBOOK/modes"
echo "Sketchbook: $SKETCHBOOK"

# ---------------------------------------------------------------------------
# 2. Warn if Processing is running: it only picks up modes when it starts

if pgrep -f 'processing\.app\.(Base|ui\.Splash)|Processing\.app/Contents' >/dev/null 2>&1; then
  echo
  echo "Processing seems to be running. Please quit it first, then run this again."
  confirm "Continue anyway?" || exit 1
fi

# ---------------------------------------------------------------------------
# 3. Find the new mode (a zip, a folder, or a nested zip from a GitHub download)

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if [ "$UNINSTALL" -eq 0 ]; then
if [ -z "$SOURCE" ]; then
  for candidate in "$SCRIPT_DIR/REPLMode.zip" "$SCRIPT_DIR"/REPLMode*.zip \
                   "$SCRIPT_DIR/REPLMode" "$SCRIPT_DIR/../build/mode/REPLMode"; do
    if [ -e "$candidate" ]; then SOURCE="$candidate"; break; fi
  done
  [ -n "$SOURCE" ] || die "no REPLMode.zip or REPLMode folder found next to this script.
Pass its location: bash install.sh path/to/REPLMode.zip"
fi
[ -e "$SOURCE" ] || die "not found: $SOURCE"

# Returns the folder that contains mode/REPLMode.jar, searching inside zips
find_mode_dir() {   # $1 = folder to search
  local jar
  jar="$(find "$1" -path '*/mode/REPLMode.jar' -print 2>/dev/null | head -n 1)"
  [ -n "$jar" ] && { dirname "$(dirname "$jar")"; return 0; }
  return 1
}

unpack() {   # $1 = zip, $2 = destination
  command -v unzip >/dev/null 2>&1 || die "'unzip' is not installed."
  unzip -q -o "$1" -d "$2" >/dev/null 2>&1 || die "could not unzip $1 (is it a REPLMode .zip?)"
}

if [ -d "$SOURCE" ]; then
  SRC_DIR="$(find_mode_dir "$SOURCE")" || die "$SOURCE does not contain mode/REPLMode.jar"
else
  unpack "$SOURCE" "$WORK/1"
  if ! SRC_DIR="$(find_mode_dir "$WORK/1")"; then
    # e.g. a GitHub Actions download: a zip that contains REPLMode.zip
    inner="$(find "$WORK/1" -name 'REPLMode*.zip' -print | head -n 1)"
    [ -n "$inner" ] || die "$SOURCE does not contain REPL Mode"
    unpack "$inner" "$WORK/2"
    SRC_DIR="$(find_mode_dir "$WORK/2")" || die "$SOURCE does not contain REPL Mode"
  fi
fi
[ -f "$SRC_DIR/mode.properties" ] || die "$SRC_DIR has no mode.properties"
VERSION="$(sed -n 's/^prettyVersion *= *//p' "$SRC_DIR/mode.properties")"

# Copy it aside first: the source may itself be an old install inside modes/
mkdir -p "$WORK/stage"
cp -R "$SRC_DIR" "$WORK/stage/REPLMode"
fi

# ---------------------------------------------------------------------------
# 4. Move old REPL Modes out of the way

is_repl_mode() {   # $1 = a folder inside modes/
  local dir="$1"
  grep -qs '^name *= *REPL Mode' "$dir/mode.properties" && return 0
  local jar
  for jar in "$dir"/mode/*.jar; do
    [ -f "$jar" ] || continue
    if command -v unzip >/dev/null 2>&1 && \
       unzip -l "$jar" 2>/dev/null | grep -q 'jm/mode/replmode/REPLMode.class'; then
      return 0
    fi
  done
  return 1
}

BACKUP_ROOT="$SKETCHBOOK/REPLMode-backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
OLD_MODES=()
if [ -d "$MODES" ]; then
  for dir in "$MODES"/*/; do
    [ -d "$dir" ] || continue
    dir="${dir%/}"
    is_repl_mode "$dir" && OLD_MODES+=("$dir")
  done
fi

if [ ${#OLD_MODES[@]} -gt 0 ]; then
  echo
  echo "Found REPL Mode already installed:"
  for dir in "${OLD_MODES[@]}"; do info "$dir"; done
  echo "These will be moved (not deleted) to: $BACKUP_ROOT/"
  confirm "OK to move them?" || die "cancelled; nothing was changed."
  mkdir -p "$BACKUP_ROOT"
  for dir in "${OLD_MODES[@]}"; do
    mv "$dir" "$BACKUP_ROOT/$(basename "$dir")-$STAMP"
    info "moved $(basename "$dir") -> $BACKUP_ROOT/$(basename "$dir")-$STAMP"
  done
fi

if [ "$UNINSTALL" -eq 1 ]; then
  echo
  if [ ${#OLD_MODES[@]} -eq 0 ]; then
    echo "REPL Mode is not installed in $MODES; nothing to do."
  else
    echo "REPL Mode removed. Restart Processing."
  fi
  exit 0
fi

# ---------------------------------------------------------------------------
# 5. Install

mkdir -p "$MODES"
cp -R "$WORK/stage/REPLMode" "$MODES/REPLMode"

echo
echo "Installed REPL Mode ${VERSION:-} to $MODES/REPLMode"
echo "Restart Processing and choose \"REPL Mode\" from the mode menu (top right)."
