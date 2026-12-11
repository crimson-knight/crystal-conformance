#!/usr/bin/env bash
# Extracts the compiler under test from a .tar.gz archive after checking the
# archive's sha256. The archive is laid out like an upstream release tarball:
# the compiler at PATH_IN_ARCHIVE runs as it is, finding its own standard
# library and libraries (LLVM comes from toolchain/homebrew-bottles.lock).
#
# Usage: scripts/install_compiler_archive.sh ARCHIVE SHA256 DESTINATION PATH_IN_ARCHIVE
#   ARCHIVE is a file path or an https:// URL. Prints the compiler's path on its
#   last line. A mismatch stops with exit 1 and extracts nothing.
set -euo pipefail

archive="${1:?usage: install_compiler_archive.sh ARCHIVE SHA256 DESTINATION PATH_IN_ARCHIVE}"
expected_sha256="${2:?missing SHA256}"
destination="${3:?missing DESTINATION}"
path_in_archive="${4:?missing PATH_IN_ARCHIVE}"

if [[ ! "$expected_sha256" =~ ^[0-9a-f]{64}$ ]]; then
  echo "install_compiler_archive: the sha256 must be 64 lowercase hex characters, not '$expected_sha256'" >&2
  exit 1
fi

download_directory="$(mktemp -d)"
trap 'rm -rf "$download_directory"' EXIT
if [[ "$archive" == https://* ]]; then
  archive_path="$download_directory/compiler.tar.gz"
  curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 --output "$archive_path" "$archive"
else
  archive_path="$archive"
fi
echo "${expected_sha256}  ${archive_path}" | shasum -a 256 -c -

mkdir -p "$destination"
tar -xzf "$archive_path" -C "$destination"
compiler_path="$destination/$path_in_archive"
if [[ ! -x "$compiler_path" ]]; then
  echo "install_compiler_archive: $path_in_archive is not an executable in the archive" >&2
  exit 1
fi
"$compiler_path" --version >&2
echo "$compiler_path"
