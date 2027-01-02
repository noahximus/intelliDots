# Cauldron command for macOS

Run `./toolsDots/aiTools/Cauldron/install.sh` from intelliDots with GNU Stow installed.
The ai-local tier includes this command in pro and everything. Put ~/.local/bin
on PATH. Use Homebrew Python 3.10+ at /opt/homebrew/bin/python3 and Node 22+.

Keep the private Cauldron checkout at ~/Developer/myWorkSpace/Cauldron or set
CAULDRON_CHECKOUT to its absolute path. Keep Crucible beside it when required
by package.json. The launcher links that dependency offline on first start.

- `cauldron start` starts the server in the background or reports the existing instance.
- `cauldron status` checks http://127.0.0.1:47183/health and verifies the process. A stopped server returns exit code 1.
- `cauldron stop` sends SIGTERM to this checkout's verified server. Finish active work before stopping it.

Open http://127.0.0.1:47183 in your browser. Closing Terminal leaves a
CLI-started server running. Finder launches are recognized too. No login
item is installed. The command leaves reaLLM and Docker previews alone.

Logs live in ~/Library/Application Support/Cauldron/server-47183.log.
Run `python3 -B test.py` here to test with temporary data and separate ports.
The uninstaller removes only the Stow link.
