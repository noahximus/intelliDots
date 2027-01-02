#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
src="${1:-$HOME/Developer/myWorkSpace/reaLLM}/router"
dst=reallm/.local/share/reallm/router
# Only the gateway, selector, synthetic scores and static dashboard.
for path in {admin,approval,gateway,knowledge,local,review,serve,strata,usage,workers}.mjs \
  {profile_choice,service,single-model,strata-worker}.py review/{app.js,index.html,style.css} \
  harness/{adaptive.py,harness.py,runtime.py,p49-1.json,p49-2.json,p49-3.json}; do
  mkdir -p "$dst/$(dirname "$path")"
  cp "$src/$path" "$dst/$path"
done
