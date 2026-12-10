#!/usr/bin/env bash
# Installs crystal-alpha from a checkout of crimson-knight/homebrew-agent-crystal
# at the release its formula pins: the arm64_tahoe bottle is downloaded from the
# tap's release, checked against the sha256 in the formula's bottle block, and
# installed from the file. The runtime dependencies must already be poured by
# scripts/install_pinned_homebrew_bottles.sh; this script checks that they are
# exactly the formulae in toolchain/homebrew-bottles.lock.
#
# Usage: scripts/install_crystal_alpha_from_tap.sh TAP_CHECKOUT
#   Prints the path of crystal-alpha on its last line. Any mismatch stops with exit 1.
set -euo pipefail

tap_checkout="$(cd "${1:?usage: install_crystal_alpha_from_tap.sh TAP_CHECKOUT}" && pwd)"
repository_root="$(cd "$(dirname "$0")/.." && pwd)"
formula_path="$tap_checkout/Formula/agent-crystal.rb"

export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_FROM_API=1 HOMEBREW_NO_INSTALL_CLEANUP=1
export HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1 HOMEBREW_NO_ENV_HINTS=1

pinned_version="$(sed -n 's/^  version "\(.*\)"$/\1/p' "$formula_path")"
root_url="$(sed -n 's/^    root_url "\(.*\)"$/\1/p' "$formula_path")"
rebuild="$(sed -n 's/^    rebuild \([0-9][0-9]*\)$/\1/p' "$formula_path")"
bottle_sha256="$(sed -n 's/^    sha256 cellar: :any, arm64_tahoe: *"\([0-9a-f]\{64\}\)"$/\1/p' "$formula_path")"
if [[ -z "$pinned_version" || -z "$root_url" || -z "$bottle_sha256" ]]; then
  echo "install_crystal_alpha_from_tap: $formula_path lacks a version, root_url, or arm64_tahoe bottle sha256" >&2
  exit 1
fi
rebuild_suffix=""
[[ -n "$rebuild" && "$rebuild" != 0 ]] && rebuild_suffix=".$rebuild"

brew tap --custom-remote crimson-knight/agent-crystal "$tap_checkout"

bottle_directory="$(mktemp -d)"
trap 'rm -rf "$bottle_directory"' EXIT
# GitHub release assets replace the bottle name's "--" with "-"; Homebrew reads
# the formula name and version from the "--" form of the file name.
asset_name="agent-crystal-${pinned_version}.arm64_tahoe.bottle${rebuild_suffix}.tar.gz"
bottle_path="$bottle_directory/agent-crystal--${pinned_version}.arm64_tahoe.bottle${rebuild_suffix}.tar.gz"
curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 \
  --output "$bottle_path" "$root_url/$asset_name"
echo "${bottle_sha256}  ${bottle_path}" | shasum -a 256 -c -
brew install --ignore-dependencies "$bottle_path"

installed_version="$(brew list --versions agent-crystal | awk '{ print $2 }')"
if [[ "$installed_version" != "$pinned_version" ]]; then
  echo "install_crystal_alpha_from_tap: installed agent-crystal $installed_version, the formula pins $pinned_version" >&2
  exit 1
fi

list_of_dependencies="$(brew deps --installed agent-crystal | sort)"
list_of_pinned_formulae="$(grep -v '^#' "$repository_root/toolchain/homebrew-bottles.lock" | awk 'NF { print $1 }' | sort)"
if [[ "$list_of_dependencies" != "$list_of_pinned_formulae" ]]; then
  echo "install_crystal_alpha_from_tap: agent-crystal's dependencies differ from toolchain/homebrew-bottles.lock" >&2
  diff <(echo "$list_of_pinned_formulae") <(echo "$list_of_dependencies") >&2 || true
  exit 1
fi

"$(brew --prefix)/bin/crystal-alpha" --version >&2
echo "$(brew --prefix)/bin/crystal-alpha"
