#!/usr/bin/env bash
# Downloads an upstream Crystal release's darwin-universal tarball, checks its
# sha256 against both toolchain/releases.lock and the digest GitHub publishes
# for the release asset, and only then extracts it.
#
# Usage: scripts/install_upstream_crystal.sh VERSION DESTINATION
#   Prints the path of the extracted bin/crystal on its last line.
#   Needs `gh` (logged in, or GH_TOKEN set) and `shasum`.
#   Any mismatch, or a version missing from the lock, stops with exit 1 and
#   extracts nothing.
set -euo pipefail

version="${1:?usage: install_upstream_crystal.sh VERSION DESTINATION}"
destination="${2:?usage: install_upstream_crystal.sh VERSION DESTINATION}"
repository_root="$(cd "$(dirname "$0")/.." && pwd)"
lock_path="$repository_root/toolchain/releases.lock"

lock_line="$(awk -v version="$version" '$1 == version { print $2, $3 }' "$lock_path")"
if [[ -z "$lock_line" ]]; then
  echo "install_upstream_crystal: $version is not in $lock_path" >&2
  exit 1
fi
asset_name="${lock_line% *}"
locked_sha256="${lock_line#* }"

published_digest="$(gh api "repos/crystal-lang/crystal/releases/tags/$version" \
  --jq ".assets[] | select(.name == \"$asset_name\") | .digest")"
if [[ "$published_digest" != "sha256:$locked_sha256" ]]; then
  echo "install_upstream_crystal: GitHub publishes ${published_digest:-no digest} for $asset_name;" \
    "the lock says sha256:$locked_sha256" >&2
  exit 1
fi

mkdir -p "$destination"
download_directory="$(mktemp -d)"
trap 'rm -rf "$download_directory"' EXIT
tarball_path="$download_directory/$asset_name"
curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 \
  --output "$tarball_path" "https://github.com/crystal-lang/crystal/releases/download/$version/$asset_name"
downloaded_sha256="$(shasum -a 256 "$tarball_path" | awk '{ print $1 }')"
if [[ "$downloaded_sha256" != "$locked_sha256" ]]; then
  echo "install_upstream_crystal: $asset_name has sha256 $downloaded_sha256, expected $locked_sha256" >&2
  exit 1
fi
echo "install_upstream_crystal: $asset_name sha256 $downloaded_sha256 matches the lock and GitHub's digest" >&2

tar -xzf "$tarball_path" -C "$destination"
compiler_path="$destination/crystal-$version-1/bin/crystal"
"$compiler_path" --version >&2
echo "$compiler_path"
