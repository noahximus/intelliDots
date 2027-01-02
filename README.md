# intelliDots

A single, self-contained repository for personal macOS configuration -- shell,
Git, terminal, editor, and optional AI tooling. No other repository is
required.

## Layout

```
intelliDots/
  profiles/                # what to install: air, air-plus, daily, everything, pro
  tiers/                   # what each tier contains, as Brewfiles
  features.yaml            # node registry: tier + path + options per node
  install.sh  uninstall.sh  status.sh  sync.sh  bootstrap.sh  ship.sh
  essentialDots/           # core shell, Git, macOS tools, general config
  toolsDots/
    devTools/
      iTerm/               # iTerm2 application, profiles, colors, preferences
      nvim/                # Neovim, LazyVim, plugins, editor tooling
      vsCode/              # VS Code application and tracked extensions
      tmux/                # tmux, its config, and the tpm plugin manager
      superfile/           # Superfile terminal file manager and themes
    aiTools/
      aiApps/              # ChatGPT, Claude, Claude Code desktop apps
      Cauldron/            # cauldron start, stop and status
      reaLLM/              # independent gateway and login agent
      localLLM/            # llama.cpp runtime, models, wrapper
      opencode/            # OpenCode and optional local-model bridge
```

Each node under `essentialDots`/`toolsDots/*` is independently installable --
`cd` into it and run its own `install.sh`/`uninstall.sh` directly -- and owns
its own files, state, and documentation. Packages are the exception: they are
declared centrally in `tiers/`, not per node, so running a node directly
installs its configuration only.

## Quick start

```bash
./install.sh
```

That installs the `daily` profile. Pick a different one for a different kind
of machine:

```bash
./install.sh --profile air          # not a development machine
./install.sh --profile everything   # every tier except optional
./install.sh --profile air --list   # preview the resolved plan
./install.sh --dry-run
```

| Profile | Tiers | Nodes | Packages |
| --- | --- | --- | --- |
| `air` | core, mac-essentials, ai-essentials | 3 | 33 |
| `air-plus` | air, plus iTerm2 on its own | 4 | 34 |
| `daily` (default) | adds dev-essentials | 7 | 53 |
| `everything` | every tier but optional | 9 | 69 |
| `pro` | everything, plus Docker Desktop and Apple Container | 9 | 71 + TG Pro on Macs with fans |

`air` is for a Mac you do not write code on: the desktop, the applications,
and the AI assistants, with no language runtimes, editors, or build tooling.
`air-plus` is the same machine with iTerm2 borrowed out of dev-essentials,
since a terminal emulator is not really a development tool and Terminal.app
means setting the MesloLGS NF font by hand.

`everything` and `pro` differ in what they are statements about:
`everything` means "every tier", a fact about this repository, and is the
right thing to test against; `pro` means "the MacBook Pro", a fact about one
machine, and is where a per-machine choice like Docker Desktop over OrbStack
gets recorded. Add machines as their own profiles rather than bending a tier
to fit one of them.

### Apple Container on the MacBook Pro

Run `./bootstrap.sh --profile pro` on a fresh Mac. The `container` pick
keeps Docker Desktop in place and installs Apple Container 1.8.0 through
Homebrew. It pins the formula, prepares the recommended ARM64 kernel and
VM init image, and caches Python 3.14.11 slim (Trixie) by manifest digest.
It leaves startup on demand. Run `container system start` when needed.

For just this runtime, use `./essentialDots/scripts/restore-apple-container.sh`.
The helper preserves existing installations of other versions and stops
with a message if it finds one. If Homebrew has moved on, it checks the
original Homebrew bottle against the recorded SHA-256 before installing it.
Review the bottle and image digests in the helper when changing versions.

### One-file fresh-Mac bootstrap

Download `bootstrap.sh`, then run it. It installs Apple's command-line tools,
Homebrew, GitHub CLI, and `yq` as needed, authenticates GitHub, clones (or
fast-forwards) `intelliDots` into `~/.config/intelliDots`, keeps a reusable
copy of itself beside it, and runs `install.sh` with the chosen profile and
`--macos-defaults`.

Override the checkout location with `--root` or `MY_CONFIG_ROOT`. Running the
script from inside an existing checkout ignores both and reuses wherever that
checkout already lives, so moving a clone does not need a flag.

Moving a checkout is safe. Every stow-using component relinks symlinks left
behind by a previous location before it stows, so `install.sh` from the new
path just works instead of aborting with "existing target is not owned by
stow". A link is only relinked when it points at the matching
node/package/path inside a real intelliDots checkout; anything else is left
alone for stow to flag as the genuine conflict it is.

```bash
chmod +x "$HOME/Downloads/bootstrap.sh"
"$HOME/Downloads/bootstrap.sh"           # daily, the default
"$HOME/Downloads/bootstrap.sh" --air
./bootstrap.sh --everything
./bootstrap.sh --dry-run
./bootstrap.sh --root "$HOME/Developer/myConfigs"   # override the default root
```

## Window managers

AeroSpace stays enabled at login. The `local` Stow package provides `wm status`,
`wm use spaceman` and `wm use aerospace`. On Apple silicon, add
`--pick anomaly-spaceman` to a normal install to include the alternative.
See [switching and recovery](essentialDots/spaceman/README.md) for first-run setup.

## Tiers and profiles

A **tier** is a set of packages and the nodes that go with them. Most sit on
two axes -- domain (`mac`, `dev`, `ai`) and depth (`essentials`, `extras`) --
alongside `core`, which every profile installs, and `ai-local`, which is a
separate concern rather than a depth:

| Tier | Holds |
| --- | --- |
| `core` | The shell config's own dependencies: stow, git, yq, jq, prompt, fzf, ripgrep... |
| `mac-essentials` | AeroSpace, borders, Stats, the everyday applications |
| `mac-extras` | Media and document conversion, extra browsers, work chat |
| `dev-essentials` | Editors, terminals, Git tooling, Python and Node toolchains |
| `dev-extras` | Database and API clients, CLI analysis tools |
| `ai-essentials` | Claude, Claude Code, ChatGPT, OpenCode |
| `ai-extras` | Standalone AI tooling nothing here depends on: LM Studio |
| `ai-local` | reaLLM, localLLM and llama.cpp |

[Cauldron](toolsDots/aiTools/Cauldron/README.md) provides `cauldron start`, `cauldron stop` and `cauldron status` from any directory.

[reaLLM](toolsDots/aiTools/reaLLM/README.md) starts at login on port 8091.
Install just its configuration with
`./toolsDots/aiTools/reaLLM/install.sh --with-reallm --no-brew`
when dependencies are already present. The separate localLLM component installs
three on-demand agents and its own CodeCompanion integration. Its services
are optional for reaLLM.

```yaml
# the integrated local stack, no standalone extras
tiers: [core, mac-essentials, dev-essentials, ai-essentials, ai-local]

# standalone tooling only -- no wrapper, no LaunchAgents
tiers: [core, mac-essentials, dev-essentials, ai-essentials, ai-extras]
```

`ai-local` includes llama.cpp, Node.js and Python for the local gateway.
`ollama-app` overlaps it and runs a background daemon besides, so it is
catalogued in `optional` -- `./install.sh --pick ollama-app`.

`ai-local` has a soft dependency on `dev-essentials`: its model downloader is
`huggingface-hub`, installed through pipx, and pipx is a dev-essentials
formula. Taking `ai-local` without it still gives a working runtime, but no
`hf` for gated downloads. The node says so rather than skipping quietly.

Each tier is a Brewfile in `tiers/`. A **profile** in `profiles/` is just a
list of the tiers it wants:

```yaml
# profiles/air.yaml
tiers:
  - core
  - mac-essentials
  - ai-essentials

options:
  essentialDots:
    macos-defaults: true
    pipx: false
```

`install.sh` reads the profile, takes its tier list, and does two things with
it: merges those tiers' Brewfiles into one deduplicated `brew bundle` run,
and installs every node in `features.yaml` whose `tier` is in the list.

That single list is the point. A node and its packages are selected by one
decision, so they cannot disagree -- the editor cannot arrive without the
extensions that configure it.

Write your own profile by dropping a YAML file into `profiles/`; it needs
only a `tiers:` list. Select tiers directly, without a profile, when you want
a one-off combination:

```bash
./install.sh --tier core --tier mac-essentials
```

### Borrowing from a tier you do not install

A profile may also name individual packages and nodes to add on top of its
tiers. `profiles/air-plus.yaml` uses both to take iTerm2 out of
`dev-essentials` without the toolchain that tier otherwise brings:

```yaml
tiers:
  - core
  - mac-essentials
  - ai-essentials

picks:                            # packages, by name, from any tier
  - iterm2
nodes:                            # node ids, added to the tier selection
  - toolsDots.devTools.iTerm
```

These are the deliberate escape hatch from the one-list rule above, and they
are the only way to break the node/package coupling -- so keep them short. A
profile that needs many of them is really asking for a new tier.

### features.yaml

`features.yaml` is the node registry: each node's `tier`, `path`, default
`options`, and (for the AI components) Neovim integration metadata.

```yaml
nodes:
  - id: toolsDots.aiTools.localLLM
    tier: ai-extras
    path: toolsDots/aiTools/localLLM
    options:
      with-local-llm: true
      with-turbo-fieldfare: false
    nvim_integration: codecompanion
    nvim_integration_path: "~/.local/share/local-llm/integrations/codecompanion.lua"
```

`options` are boolean flags forwarded to that node's own `install.sh` as
`--<key>` when the effective value is `true`. A profile's own `options` for a
node override these key-by-key; a matching CLI flag forces one on or off for
a single run on top of both:

```bash
./install.sh --no-macos-defaults    # install the profile, leave System Settings alone
./install.sh --no-pipx
./install.sh --with-turbo-fieldfare
./install.sh --no-turbo-fieldfare
```

`--no-<key>` beats everything, including `--<key>` in the same command and in
either order. Turning something off is the safe direction, so an explicit
refusal is never silently overridden.

Nodes install in the order they appear in `features.yaml`. `--only` and
`--skip` narrow a run further, but they narrow *within* the selected tiers --
`--only` cannot reach a node whose tier the profile did not select:

```bash
./install.sh --skip toolsDots.devTools.vsCode

# localLLM is ai-local, so daily does not select it; name a profile that
# does, or select the tier directly.
./install.sh --profile everything --only toolsDots.aiTools.localLLM
./install.sh --tier ai-local --only toolsDots.aiTools.localLLM --with-turbo-fieldfare
```

## The optional tier

`tiers/optional.Brewfile` is a catalogue, not a queue. Every line in it is
commented out and **no profile ever installs it**. It holds the choices that
are mutually exclusive or machine-specific -- Docker Desktop versus OrbStack,
Raycast versus Maccy, `uv`, the work-chat apps -- written down next to each
other with the tradeoff in a comment.

Install one by name:

```bash
./install.sh --pick orbstack
./install.sh --pick raycast --pick uv
```

`--pick` copies just that line into the merged Brewfile for one run and
leaves the file untouched. Because `optional.Brewfile` stays commented, an
uninstall never sweeps up something you picked deliberately.

`--pick` searches every tier, not only `optional`, so it can also borrow a
single package from a tier this profile does not install:

```bash
./install.sh --profile air --pick iterm2
```

## TG Pro is chosen by hardware, not by tier

TG Pro only makes sense on a Mac that has fans, so it is not in any tier.
`install.sh` adds it to the merged Brewfile when `mac-essentials` is selected
*and* the machine has fans, and `macos-defaults.sh` writes its preferences
under the same condition plus TG Pro actually being installed. Both read
`machine_has_fans()` from `essentialDots/scripts/lib/hardware.sh`, so they
cannot disagree.

Every Apple Silicon MacBook Air is fanless, so an Air skips it and Stats owns
the menu-bar temperature readout instead. `./install.sh --pick tg-pro` forces
the app on anyway; its fan-related preferences still will not be written on a
machine with no fans.

`./status.sh` reports the decision this machine gets.

## AI tools automatically customize Neovim (and skip cleanly without it)

Installing `localLLM` or `opencode` enables matching Neovim customization
-- CodeCompanion for `localLLM`, terminal keymaps for `opencode` -- with
no explicit wiring in `install.sh`. Each AI component stows a small Lua spec
to a well-known path under `~/.local/share`, and the corresponding `nvim`
plugin file checks for that file **at Neovim startup** (not at install time)
and loads it if present:

- `localLLM` -> `~/.local/share/local-llm/integrations/codecompanion.lua`,
  loaded by `nvim`'s `plugins/codecompanion.lua`.
- `opencode` -> `~/.local/share/opencode/integrations/nvim-toggleterm.lua`,
  loaded by `nvim`'s `plugins/opencode.lua`.

Because the check happens at Neovim startup rather than install time, install
order never matters, and installing either AI tool without `nvim` is always
safe: the stowed file just sits unused on disk. Installing `nvim` without
either AI tool is equally safe: both plugin files fall back to a default (or
to contributing nothing) with no errors and no dead keymaps.

`status.sh` reports whether each integration is currently active.

## Other commands

```bash
./status.sh                          # tiers, node selection, integrations, TG Pro
./status.sh --profile air            # resolve against a different profile
./uninstall.sh                       # uninstall every node, bottom-to-top
./uninstall.sh --tier ai-essentials  # drop a whole tier
./uninstall.sh --only essentialDots
./sync.sh                            # git pull --ff-only, then re-run install.sh
./sync.sh --profile air              # arguments pass straight through
./ship.sh --dry-run                  # commit + push this checkout to GitHub
```

`--essential` and `--full` still work on `install.sh` and `bootstrap.sh` as
deprecated aliases for `--profile daily` and `--profile everything`. They
print a notice and will be removed.

## A note on bash

These scripts run on a fresh Mac, before `install.sh` has bootstrapped
Homebrew -- so `/usr/bin/env bash` is still macOS's system bash **3.2**.
Nothing here may use bash 4+ features: no `mapfile`/`readarray`, no
associative arrays, no `${var^^}`. Check changes with `/bin/bash -n`, not
just the Homebrew bash on your PATH.
