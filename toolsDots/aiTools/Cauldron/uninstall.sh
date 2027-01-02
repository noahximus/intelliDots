#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
flags=(--dir="$root" --target="$HOME" --no-folding --delete)
case "${1:-}" in
  --dry-run) flags+=(--simulate) ;;
  '') ;;
  *) echo "Usage: ./uninstall.sh [--dry-run]" >&2; exit 2 ;;
esac
stow "${flags[@]}" cauldron
