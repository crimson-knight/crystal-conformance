#!/usr/bin/env bash
# Installs crystal-alpha from the release bottle that a checkout of
# crimson-knight/homebrew-agent-crystal pins, without Homebrew loading any
# formula code from the tap. The formula file is only read as text, for the
# release version, the bottle URL, and the bottle's sha256.
#
# The bottle is downloaded from the tap's release and checked against that
# sha256 before anything is unpacked. The verified bottle is then unpacked
# into the Cellar and relocated the way Homebrew pours a bottle: the
# @@HOMEBREW_...@@ placeholders in text files and in Mach-O load commands are
# replaced with this machine's paths, and each changed Mach-O file is signed
# again (ad hoc). Last, it runs the formula's post-install step (the ECR macro
# run seed) the way the formula does.
#
# The runtime dependencies must already be poured by
# scripts/install_pinned_homebrew_bottles.sh. This script checks that the
# formula's runtime dependencies and theirs are exactly the formulae in
# toolchain/homebrew-bottles.lock.
#
# Usage: scripts/install_crystal_alpha_from_tap.sh TAP_CHECKOUT
#   Settings, each read from the environment:
#     HOMEBREW_PREFIX_PATH  default: `brew --prefix`; where the pinned bottles live
#     CELLAR_PATH           default: $HOMEBREW_PREFIX_PATH/Cellar; where the keg goes
#   Prints the path of crystal-alpha on its last line. Any mismatch stops with exit 1.
set -euo pipefail

tap_checkout="$(cd "${1:?usage: install_crystal_alpha_from_tap.sh TAP_CHECKOUT}" && pwd)"
repository_root="$(cd "$(dirname "$0")/.." && pwd)"
formula_path="$tap_checkout/Formula/agent-crystal.rb"
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_FROM_API=1 HOMEBREW_NO_ENV_HINTS=1
homebrew_prefix="${HOMEBREW_PREFIX_PATH:-$(brew --prefix)}"
cellar="${CELLAR_PATH:-$homebrew_prefix/Cellar}"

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

# The formula's runtime dependencies (no `=> :build` or `=> :test`), plus each
# one's own installed dependencies, must be exactly the pinned bottles.
list_of_direct_dependencies="$(sed -n 's/^  depends_on "\([^"]*\)"$/\1/p' "$formula_path")"
list_of_dependencies="$(
  for dependency in $list_of_direct_dependencies; do
    echo "$dependency"
    brew deps --installed "$dependency"
  done | sort -u
)"
list_of_pinned_formulae="$(grep -v '^#' "$repository_root/toolchain/homebrew-bottles.lock" | awk 'NF { print $1 }' | sort)"
if [[ "$list_of_dependencies" != "$list_of_pinned_formulae" ]]; then
  echo "install_crystal_alpha_from_tap: agent-crystal's runtime dependencies differ from toolchain/homebrew-bottles.lock" >&2
  diff <(echo "$list_of_pinned_formulae") <(echo "$list_of_dependencies") >&2 || true
  exit 1
fi

bottle_directory="$(mktemp -d)"
trap 'rm -rf "$bottle_directory"' EXIT
asset_name="agent-crystal-${pinned_version}.arm64_tahoe.bottle${rebuild_suffix}.tar.gz"
bottle_path="$bottle_directory/$asset_name"
curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 \
  --output "$bottle_path" "$root_url/$asset_name"
echo "${bottle_sha256}  ${bottle_path}" | shasum -a 256 -c -

keg="$cellar/agent-crystal/$pinned_version"
if [[ -e "$keg" ]]; then
  echo "install_crystal_alpha_from_tap: $keg already exists" >&2
  exit 1
fi
mkdir -p "$cellar"
tar -xzf "$bottle_path" -C "$cellar"
if [[ ! -x "$keg/bin/crystal-alpha" ]]; then
  echo "install_crystal_alpha_from_tap: the bottle holds no agent-crystal/$pinned_version/bin/crystal-alpha" >&2
  exit 1
fi

relocate() {
  sed -e "s|@@HOMEBREW_CELLAR@@|$cellar|g" -e "s|@@HOMEBREW_PREFIX@@|$homebrew_prefix|g" \
    -e "s|@@HOMEBREW_REPOSITORY@@|$homebrew_prefix|g" -e "s|@@HOMEBREW_LIBRARY@@|$homebrew_prefix/Library|g"
}

# Text files: replace the placeholders in place, keeping each file's mode.
# A bottle with no text placeholders is fine: grep finding nothing is not an error.
{ grep -rlI '@@HOMEBREW_' "$keg" || true; } | while read -r text_path; do
  relocate < "$text_path" > "$text_path.relocated"
  chmod "$(stat -f '%Lp' "$text_path")" "$text_path.relocated"
  mv "$text_path.relocated" "$text_path"
done

# Mach-O files: rewrite each placeholder path in the load commands, then sign
# the file again, since a changed Mach-O file loses its signature.
find "$keg" -type f -perm -u+x -o -type f -name '*.dylib' | while read -r binary_path; do
  file -b "$binary_path" | grep -q 'Mach-O' || continue
  list_of_changes=()
  while read -r library_path; do
    list_of_changes+=(-change "$library_path" "$(echo "$library_path" | relocate)")
  done < <(otool -L "$binary_path" | awk 'NR > 1 && /@@HOMEBREW_/ { print $1 }')
  while read -r run_path; do
    list_of_changes+=(-rpath "$run_path" "$(echo "$run_path" | relocate)")
  done < <(otool -l "$binary_path" | awk '/cmd LC_RPATH/ { getline; getline; if ($2 ~ /@@HOMEBREW_/) print $2 }')
  [[ ${#list_of_changes[@]} -eq 0 ]] && continue
  install_name_tool "${list_of_changes[@]}" "$binary_path" 2>/dev/null
  codesign --force --sign - "$binary_path"
done

if grep -rl '@@HOMEBREW_' "$keg" >/dev/null; then
  echo "install_crystal_alpha_from_tap: placeholders remain after relocation:" >&2
  grep -rl '@@HOMEBREW_' "$keg" >&2
  exit 1
fi

crystal_alpha="$keg/bin/crystal-alpha"
"$crystal_alpha" --version >&2

# The formula's post-install step: build the ECR macro run seed once for this keg.
seed_cache="$(mktemp -d)"
CRYSTAL_CACHE_DIR="$seed_cache" CRYSTAL_OPTS="--mcpu generic" \
  "$crystal_alpha" run "$keg/libexec/seed_macro_run.cr" -- "$crystal_alpha" "$keg/share/agent-crystal/src"
rm -rf "$seed_cache"

echo "$crystal_alpha"
