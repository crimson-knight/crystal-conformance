#!/usr/bin/env bash
# Runs the whole suite on the Mac Studio against every upstream release in
# toolchain/releases.lock and crystal-alpha, one after another. Writes one
# report per compiler (<label>.jsonl and <label>.log), a comparison of each with
# the newest upstream release, and summary.txt, into $REPORT_DIRECTORY.
#
# An upstream release is taken from $TOOLCHAIN/compilers/crystal-<version>-1/bin/crystal.
# One the toolchain lacks is installed under $UPSTREAM_DOWNLOADS by
# scripts/install_upstream_crystal.sh, which checks its sha256 against the lock
# and GitHub's digest (it needs `gh`). crystal-alpha is $TOOLCHAIN/bin/crystal-alpha.
#
# Settings, each read from the environment:
#   TOOLCHAIN                      default $HOME/toolchain
#   CONFORMANCE_UPSTREAM_VERSIONS  default: every version in toolchain/releases.lock, oldest
#                                  first; the last one is the reference the others are compared with
#   JOBS                           default: the machine's cores minus two
#   REPORT_DIRECTORY               default runs/studio-<UTC time> in this repository
#   UPSTREAM_DOWNLOADS             default work/upstream in this repository
#
# The harness is built with the toolchain's crystal-alpha. Exits 1 when any
# compiler misses an expectation, after every compiler has run.
set -euo pipefail

repository_root="$(cd "$(dirname "$0")/.." && pwd)"
toolchain="${TOOLCHAIN:-$HOME/toolchain}"
locked_versions="$(grep -v '^#' "$repository_root/toolchain/releases.lock" | awk 'NF { print $1 }' | tr '\n' ' ')"
list_of_versions=(${CONFORMANCE_UPSTREAM_VERSIONS:-$locked_versions})
worker_count="${JOBS:-$(($(sysctl -n hw.ncpu) - 2))}"
report_directory="${REPORT_DIRECTORY:-$repository_root/runs/studio-$(date -u +%Y%m%dT%H%M%SZ)}"
upstream_downloads="${UPSTREAM_DOWNLOADS:-$repository_root/work/upstream}"
crystal_alpha="$toolchain/bin/crystal-alpha"

list_of_pairs=()
for version in "${list_of_versions[@]}"; do
  compiler_path="$toolchain/compilers/crystal-$version-1/bin/crystal"
  if [[ ! -x "$compiler_path" ]]; then
    compiler_path="$upstream_downloads/crystal-$version-1/bin/crystal"
    if [[ ! -x "$compiler_path" ]]; then
      echo "== $version is not in $toolchain; installing the verified release tarball"
      compiler_path="$("$repository_root/scripts/install_upstream_crystal.sh" "$version" "$upstream_downloads" | tail -1)"
    fi
  fi
  list_of_pairs+=("upstream-$version=$compiler_path")
done
list_of_pairs+=("crystal-alpha=$crystal_alpha")
reference_version="${list_of_versions[${#list_of_versions[@]}-1]}"

exec "$repository_root/scripts/run_matrix.sh" --build-with "$crystal_alpha" --jobs "$worker_count" \
  --reports "$report_directory" --reference "upstream-$reference_version" "${list_of_pairs[@]}"
