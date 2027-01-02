# reaLLM for intelliDots

The ai-local tier includes this component in pro and everything. The separate
localLLM agents remain on demand. This component leaves their settings alone.

The gateway source is private. On a new Mac, first clone it with an authorized
GitHub account if the checkout is absent.

```sh
gh repo clone noahximus/reaLLM "$HOME/Developer/myWorkSpace/reaLLM"
```

Without a checkout or an existing local snapshot the installer skips this
component, leaving the rest of the profile available.

With Homebrew Stow, Node 22+, Python 3.10+ and llama.cpp installed under
/opt/homebrew on Apple Silicon, run from the repository root

```sh
./toolsDots/aiTools/reaLLM/install.sh --with-reallm --no-brew
reaLLM status
```

To include the tier packages, use
`./install.sh --tier ai-local --only toolsDots.aiTools.reaLLM`.
Add --dry-run to preview. The root installer handles Homebrew.

The installer copies an allowlist of runtime files from the private checkout
into the Git-ignored reallm/.local/share/ directory. Stow links the CLI and
the local gateway snapshot. Keep the snapshot out of public commits. The CLI prefers the
full checkout in ~/Developer/myWorkSpace/reaLLM. REALLM_CHECKOUT overrides
that location for a shell invocation. Without the checkout, the bundled
gateway supports start, status, stop, serve and knowledge. Refresh it from
reviewed sources with ./sync-runtime.sh in this directory and review the diff.
The snapshot includes synthetic calibration results. New model or runtime
versions may require fresh calibration in the full checkout.

The user LaunchAgent local.reallm.start runs reaLLM start at GUI login.
It exits once the gateway is ready. The gateway remains on 127.0.0.1:8091
and loads models on demand. Use reaLLM stop to stop it until the next login
or manual start. Inspect ~/Library/Application Support/reaLLM/login.log
and gateway.log for startup problems.

Supply weights separately under ~/Models, including
qwen/general/Qwen3-8B-Q4_K_M.gguf for general chat and
baai/embedding/bge-m3-Q8_0.gguf for embeddings. Strata and Grimoire are
optional external services for specialist planning and knowledge requests.
The package excludes weights, app credentials, logs and personal data.

To remove the registration and links, stop the gateway first if desired,
then run ./uninstall.sh --only toolsDots.aiTools.reaLLM from the repository
root. Models, runtime data and the source checkout remain intact.
