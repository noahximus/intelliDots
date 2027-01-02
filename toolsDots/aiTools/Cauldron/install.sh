#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
. "$root/../../../essentialDots/scripts/lib/stow-migrate.sh"
dry=false
for arg in "$@"; do
  case "$arg" in
    --no-brew) ;;
    --dry-run) dry=true ;;
    -h|--help) echo 'Usage: ./install.sh [--no-brew] [--dry-run]'; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done
flags=(--dir="$root" --target="$HOME" --no-folding --restow)
if $dry; then
  stow "${flags[@]}" --simulate cauldron
else
  stow_migrate "$root" "$HOME" cauldron
  stow "${flags[@]}" cauldron
  echo 'Installed cauldron. Run cauldron status.'
fi
