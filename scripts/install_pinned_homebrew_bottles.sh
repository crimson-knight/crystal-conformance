#!/usr/bin/env bash
# Pours every bottle in toolchain/homebrew-bottles.lock, in order: each one is
# downloaded from GHCR by its pinned sha256, checked against it, and installed
# from the file. A keg the machine already has for that formula is removed
# first, so the keg in use is the one poured from the checked file.
#
# Usage: scripts/install_pinned_homebrew_bottles.sh
#   Meant for CI runners (arm64 macOS 26); it replaces kegs on the machine.
#   Any mismatch stops with exit 1.
set -euo pipefail

repository_root="$(cd "$(dirname "$0")/.." && pwd)"
lock_path="$repository_root/toolchain/homebrew-bottles.lock"
bottle_directory="$(mktemp -d)"
trap 'rm -rf "$bottle_directory"' EXIT

export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_FROM_API=1 HOMEBREW_NO_INSTALL_CLEANUP=1
export HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1 HOMEBREW_NO_ENV_HINTS=1

echo "runner image: ${ImageOS:-unknown} ${ImageVersion:-unknown}"
grep -v '^#' "$lock_path" | while read -r formula pinned_version bottle_sha256; do
  [[ -z "$formula" ]] && continue
  if [[ ! "$bottle_sha256" =~ ^[0-9a-f]{64}$ ]]; then
    echo "install_pinned_homebrew_bottles: $formula has no valid sha256 in $lock_path" >&2
    exit 1
  fi
  bottle_version="${pinned_version%_0}"
  ghcr_repository="${formula//@//}"
  bottle_path="$bottle_directory/${formula}--${bottle_version}.arm64_tahoe.bottle.tar.gz"
  curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 \
    --header "Authorization: Bearer QQ==" --output "$bottle_path" \
    "https://ghcr.io/v2/homebrew/core/${ghcr_repository}/blobs/sha256:${bottle_sha256}"
  echo "${bottle_sha256}  ${bottle_path}" | shasum -a 256 -c -
  if brew list --versions "$formula" >/dev/null 2>&1; then
    echo "replacing the machine's $(brew list --versions "$formula")"
    brew uninstall --force --ignore-dependencies "$formula"
  fi
  brew install --ignore-dependencies "$bottle_path"
  installed="$(brew list --versions "$formula")"
  if [[ "$installed" != "$formula $bottle_version" ]]; then
    echo "install_pinned_homebrew_bottles: installed '$installed', the lock pins '$formula $bottle_version'" >&2
    exit 1
  fi
done
