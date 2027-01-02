#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
. "$root/../../../essentialDots/scripts/lib/stow-migrate.sh"
dry=false
enabled=false
for arg in "$@"; do
  case "$arg" in
    --with-reallm) enabled=true ;;
    --no-brew) ;; # Root installer owns packages.
    --dry-run) dry=true ;;
    --help|-h) echo "Usage: ./install.sh --with-reallm [--no-brew] [--dry-run]"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done
$enabled || { echo "reaLLM skipped. Pass --with-reallm to install."; exit 0; }
label=local.reallm.start
domain="gui/$(id -u)"
agent="$HOME/Library/LaunchAgents/$label.plist"
flags=(--dir="$root" --target="$HOME" --no-folding --restow)
if $dry; then
  echo "Would stow reaLLM and register $agent for login"
  stow "${flags[@]}" --simulate reallm
  exit
fi
project="$HOME/Developer/myWorkSpace/reaLLM"
if [[ -x "$project/reaLLM" && -f "$project/router/serve.mjs" ]]; then
  "$root/sync-runtime.sh" "$project"
elif [[ ! -f "$root/reallm/.local/share/reallm/router/serve.mjs" ]]; then
  echo "Skipping reaLLM. Install the private checkout at $project first." >&2
  exit 0
fi
export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin
node -e 'process.exit(Number(process.versions.node.split(".")[0])<22 ? 1 : 0)' || { echo 'Install Node 22+ first.' >&2; exit 1; }
[[ -x /opt/homebrew/bin/python3 ]] || { echo 'Install Homebrew Python first.' >&2; exit 1; }
if [[ -L "$agent" ]]; then echo "Refusing to replace a symlink at $agent" >&2; exit 1; fi
stow_migrate "$root" "$HOME" reallm
stow "${flags[@]}" reallm
mkdir -p "$HOME/Library/LaunchAgents"
mkdir -p -m 700 "$HOME/Library/Application Support/reaLLM"
python3 - "$agent" "$label" <<'PY'
from pathlib import Path
import os,plistlib,sys,tempfile
agent,label=Path(sys.argv[1]),sys.argv[2]
home=Path.home()
log=str(home/'Library/Application Support/reaLLM/login.log')
job=dict(Label=label,ProgramArguments=[str(home/'.local/bin/reaLLM'),'start'],
         RunAtLoad=True,AbandonProcessGroup=True,
         EnvironmentVariables=dict(PATH=os.environ['PATH'],HOME=str(home)),
         StandardOutPath=log,StandardErrorPath=log)
if agent.exists():
    prev=dict(job,ProgramArguments=[str(home/'Developer/myWorkSpace/reaLLM/reaLLM'),'start'])
    if plistlib.loads(agent.read_bytes()) not in (job,prev):
        sys.exit('Existing login job differs. Preserving it.')
with tempfile.NamedTemporaryFile(dir=agent.parent,delete=False) as f:
    plistlib.dump(job,f)
os.replace(f.name,agent)
PY
plutil -lint "$agent"
if launchctl print "$domain/$label" >/dev/null 2>&1; then
  launchctl bootout "$domain/$label"
fi
launchctl bootstrap "$domain" "$agent"
echo "reaLLM registered at login. Check with reaLLM status."
