#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
label=local.reallm.start
agent="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"
flags=(--dir="$root" --target="$HOME" --no-folding --delete)
case "${1:-}" in
  --dry-run) echo "Would unregister the managed reaLLM login item and unlink reaLLM"; stow "${flags[@]}" --simulate reallm; exit ;;
  '') ;;
  *) echo "Usage: ./uninstall.sh [--dry-run]" >&2; exit 2 ;;
esac
if [[ -f "$agent" && ! -L "$agent" ]] &&
   [[ "$(plutil -extract ProgramArguments.0 raw "$agent")" == "$HOME/.local/bin/reaLLM" ]] &&
   [[ "$(plutil -extract Label raw "$agent")" == "$label" ]]; then
  if launchctl print "$domain/$label" >/dev/null 2>&1; then
    launchctl bootout "$domain/$label"
  fi
  unlink "$agent"
fi
stow "${flags[@]}" reallm
echo 'Removed links and login registration. Running services, models and app data were preserved.'
