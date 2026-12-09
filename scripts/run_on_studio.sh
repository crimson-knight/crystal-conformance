#!/usr/bin/env bash
# Runs the whole suite on the Mac Studio against its six compilers: the
# upstream releases in $TOOLCHAIN/compilers/crystal-<version>-1/bin/crystal and
# crystal-alpha in $TOOLCHAIN/bin/crystal-alpha. Writes one report per compiler
# (<label>.jsonl and <label>.log), a comparison of each with the newest upstream
# release, and summary.txt, into $REPORT_DIRECTORY.
#
# Settings, each read from the environment:
#   TOOLCHAIN                      default $HOME/toolchain
#   CONFORMANCE_UPSTREAM_VERSIONS  default "1.20.3 1.21.0 1.21.1 1.22.1 1.22.2", oldest first;
#                                  the last one is the reference the others are compared with
#   JOBS                           default: the machine's cores minus two
#   REPORT_DIRECTORY               default runs/studio-<UTC time> in this repository
#
# The harness is built with the toolchain's crystal-alpha. Exits 1 when any
# compiler misses an expectation, after every compiler has run.
set -euo pipefail

repository_root="$(cd "$(dirname "$0")/.." && pwd)"
toolchain="${TOOLCHAIN:-$HOME/toolchain}"
list_of_versions=(${CONFORMANCE_UPSTREAM_VERSIONS:-1.20.3 1.21.0 1.21.1 1.22.1 1.22.2})
worker_count="${JOBS:-$(( $(sysctl -n hw.ncpu) - 2 ))}"
report_directory="${REPORT_DIRECTORY:-$repository_root/runs/studio-$(date -u +%Y%m%dT%H%M%SZ)}"
crystal_alpha="$toolchain/bin/crystal-alpha"

list_of_pairs=()
for version in "${list_of_versions[@]}"; do
  list_of_pairs+=("upstream-$version=$toolchain/compilers/crystal-$version-1/bin/crystal")
done
list_of_pairs+=("crystal-alpha=$crystal_alpha")
reference_version="${list_of_versions[${#list_of_versions[@]}-1]}"

exec "$repository_root/scripts/run_matrix.sh" --build-with "$crystal_alpha" --jobs "$worker_count" \
  --reports "$report_directory" --reference "upstream-$reference_version" "${list_of_pairs[@]}"
