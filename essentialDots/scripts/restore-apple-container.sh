#!/usr/bin/env bash
# Restore Apple Container on Apple silicon without enabling a login service.
set -euo pipefail

version=1.8.0
python_digest=sha256:078a9749779e596fb8de1df43eec3501f730393f537766141fddf557b376d179
python_image="docker.io/library/python@${python_digest}"
init_image=ghcr.io/apple/containerization/vminit:0.60.1
init_digest=sha256:1cd03fe3b4dce2c9b3ce8bd996054f62b80874dbe1eea3fad495df29e736bccb
root="${HOME}/Library/Application Support/com.apple.container"

fail() { echo "Apple Container: $*" >&2; exit 1; }
[[ "$(uname -m)" == arm64 ]] || fail "Apple silicon required"
prefix="$(brew --prefix)"
cli="${prefix}/bin/container"
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1

# A Homebrew pin applies to an installed version. Restore the original
# bottle on fresh installs even after the upstream formula changes.
install_bottle() (
  case "$(sw_vers -productVersion)" in
    27.*) platform=arm64_golden_gate; sha=cddad208475cdca2f303c9a5a9e562358327efcdba8a557b513ac5ee0ddd8a6f ;;
    26.*) platform=arm64_tahoe; sha=8afb97868cdec0fceae536b81ef3a48d9968ca199dddc0604d1ce6c6e1e62a58 ;;
    *) fail "Review bottle compatibility for this macOS release" ;;
  esac
  tmp="$(mktemp -d)"
  file="$tmp/container--$version.$platform.bottle.tar.gz"
  trap 'rm -f "$file"; rmdir "$tmp"' EXIT
  curl -q -fsS 'https://ghcr.io/token?service=ghcr.io&scope=repository:homebrew/core/container:pull' |
    jq -er '"Authorization: Bearer " + (.token | select(length > 0))' |
    curl -q -fsSL --proto '=https' --retry 3 -H @- -o "$file" \
      "https://ghcr.io/v2/homebrew/core/container/blobs/sha256:$sha"
  echo "$sha  $file" | shasum -a 256 -c -
  brew install "$file"
)

installed="$(brew list --versions --formula container || true)"
if [[ -z "$installed" ]]; then
  if command -v container >/dev/null || [[ -e "$cli" || -L "$cli" || -e "$prefix/libexec/container" ]]; then
    fail "Found another installation. Leaving it unchanged."
  fi
  install_bottle
fi
[[ "$(brew list --versions --formula container)" == "container $version" ]] ||
  fail "Expected $version. Leaving the installed version unchanged."
[[ "$("$cli" --version)" == "container CLI version $version "* ]] || fail "Unexpected CLI version"
brew list --pinned | grep -Fx container >/dev/null || brew pin container

# 1.8.0 hides system images from "image inspect". Read the local index
# to check both the tag and the ARM64 manifest before skipping a pull.
cached() {
  local index blobs="$root/content/blobs/sha256"
  [[ -f "$root/state.json" ]] || return 1
  index="$(jq -er --arg ref "$1" '.[$ref].digest' "$root/state.json")" || return 1
  [[ "$index" =~ ^sha256:[0-9a-f]{64}$ && -s "$blobs/${2#sha256:}" && -s "$blobs/${index#sha256:}" ]] || return 1
  jq -e --arg digest "$2" 'any(.manifests[]; .digest == $digest)' \
    "$blobs/${index#sha256:}" >/dev/null
}

kernel="$root/kernels/default.kernel-arm64"
if [[ -s "$kernel" ]] && cached "$init_image" "$init_digest" && cached "$python_image" "$python_digest"; then
  echo "Apple Container $version and both images are already present"
  exit 0
fi

# Only stop a server started by this script, and never stop someone else's work.
runtime_status() { "$cli" system status --format json; }
stop_if_idle() {
  if runtime_status | jq -e '.resources.containersTotal == 0' >/dev/null; then
    "$cli" system stop
  fi
}
# The CLI exits 1 when stopped but still emits a JSON status.
status="$(runtime_status || true)"
case "$(jq -er .status <<<"$status")" in
  unregistered|stopped|"not running")
    "$cli" system start --disable-kernel-install
    trap stop_if_idle EXIT
    ;;
  running) ;;
  *) fail "Cannot determine server state" ;;
esac
if [[ ! -s "$kernel" ]]; then
  [[ ! -L "$kernel" && ! -e "$kernel" ]] || fail "Check existing kernel"
  "$cli" system kernel set --recommended
fi
[[ -s "$kernel" ]] || fail "Missing ARM64 kernel"

ensure_image() {
  cached "$1" "$2" && return 0
  if [[ -f "$root/state.json" ]] && jq -e --arg ref "$1" 'has($ref)' "$root/state.json" >/dev/null; then
    fail "Existing image differs from the expected manifest for $1"
  fi
  "$cli" image pull --progress none --platform linux/arm64 "$1"
  cached "$1" "$2" || fail "Manifest mismatch for $1"
}
ensure_image "$init_image" "$init_digest"
ensure_image "$python_image" "$python_digest"
echo "Apple Container $version and the pinned ARM64 Python image are ready"
