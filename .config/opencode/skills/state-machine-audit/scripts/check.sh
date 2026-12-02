#!/usr/bin/env bash
# Run everystate, a TLC-compatible TLA+ model checker kept in this skill's .tools/ directory.
# At most once a day it looks up the latest release, verifies the download against the sha256
# digest GitHub publishes for it, and switches to it. If the lookup fails, it runs the build it has.
# Usage: check.sh [everystate options] Spec.tla
set -euo pipefail

repo=mattzcarey/everystate
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/.tools"
mkdir -p "$tools"
current="$(cat "$tools/current" 2>/dev/null || true)"

# Runs in an `||` context, where set -e is off: every step that can fail returns explicitly.
update() {
  local plat release tag url digest tmp got
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64)  plat=linux-x64 ;;
    Linux-aarch64) plat=linux-arm64 ;;
    Darwin-arm64)  plat=darwin-arm64 ;;
    Darwin-x86_64) plat=darwin-x64 ;;
    *) echo "check.sh: no everystate build for $(uname -sm)" >&2; return 1 ;;
  esac
  release="$(curl -fsSL --max-time 15 "https://api.github.com/repos/$repo/releases/latest")" || return 1
  read -r tag url digest < <(python3 -I -c '
import json, sys
release = json.load(sys.stdin)
for asset in release["assets"]:
    if asset["name"] == f"everystate-{sys.argv[1]}.tar.gz" and (asset.get("digest") or "").startswith("sha256:"):
        print(release["tag_name"], asset["browser_download_url"], asset["digest"][7:])
' "$plat" <<<"$release")
  [[ -n ${digest:-} ]] || return 1

  if [[ $tag != "$current" ]]; then
    tmp="$(mktemp -d "$tools/tmp.XXXXXX")" || return 1
    curl -fsSL -o "$tmp/es.tgz" "$url" || { rm -rf "$tmp"; return 1; }
    if command -v sha256sum >/dev/null; then got="$(sha256sum <"$tmp/es.tgz")"; else got="$(shasum -a 256 <"$tmp/es.tgz")"; fi
    if [[ ${got%% *} != "$digest" ]]; then
      rm -rf "$tmp"
      echo "check.sh: checksum mismatch for everystate-$plat $tag" >&2
      return 1
    fi
    mkdir "$tmp/bin" && tar -xzf "$tmp/es.tgz" -C "$tmp/bin" || { rm -rf "$tmp"; return 1; }
    rm -rf "$tools/everystate-$tag"
    mv "$tmp/bin" "$tools/everystate-$tag" || { rm -rf "$tmp"; return 1; }
    rm -rf "$tmp"
    echo "$tag" >"$tools/current"
    [[ -z $current ]] || rm -rf "$tools/everystate-$current"
    echo "check.sh: everystate ${current:-(none)} -> $tag" >&2
    current=$tag
  fi
  touch "$tools/checked"
}

if [[ -z $current || ! -x $tools/everystate-$current/everystate || -z "$(find "$tools/checked" -mmin -1440 2>/dev/null)" ]]; then
  update || echo "check.sh: could not check for an everystate update" >&2
fi
[[ -n $current && -x $tools/everystate-$current/everystate ]] || { echo "check.sh: everystate is not available" >&2; exit 2; }
exec "$tools/everystate-$current/everystate" "$@"
