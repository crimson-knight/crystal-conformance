# crystal-conformance

A language conformance suite for Crystal compilers. It proves that
[crystal-alpha](https://github.com/crimson-knight/crystal/tree/incremental-compilation)
stays compatible with upstream Crystal for applications.

crystal-alpha is developed separately from upstream Crystal and takes none of
its changes by merging. Application compatibility is held by this suite: every
case is a small Crystal program with an expected result that was confirmed on
upstream releases, and crystal-alpha must produce the same result. The
reference is every upstream release from 1.20.3 on, plus 1.22.3.

The suite judges compilers, so it lives apart from any one of them. The
compiler's CI runs it pinned to a commit of this repository, and the check is
required on every pull request.

## How a case looks

A case is one `.cr` file under `cases/<area>/<form>/`. Its leading block of
`# key: value` comment lines is its header; the program follows.

```crystal
# conformance-case: control_flow/if/basic
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2
# exit: 0

if 1 < 2
  puts "yes"
end
```

The expected stdout of a `run` case sits beside it in `basic.stdout`.

| Header | Meaning |
|---|---|
| `conformance-case` | the case id; it equals the file's path under `cases/` without `.cr` |
| `kind` | `run` (compile, run, compare stdout and exit code) or `compile_error` |
| `source` | provenance: `hand`, `grammar`, `book`, or `upstream-spec` |
| `area` | one of the 13 language areas below; the case sits under that folder |
| `origin` | where a converted case came from, for example `spec/compiler/codegen/while_spec.cr:12 @1.22.2` |
| `confirmed` | every upstream release on which the case met its expectation, for example `1.20.3, 1.21.1, 1.22.2` |
| `changed-in` | the upstream release that changed the case's result |
| `exit` | expected exit code of a `run` case (default 0) |
| `stderr-contains` | text the program's stderr must contain |
| `error-line` | the line of the case file a `compile_error` case must fail at (the header counts) |
| `error-phase` | the compiler phase that must reject it, for example `parse` or `semantic-main` |
| `upstream-error` | upstream's message, kept for people to read; it is never compared |
| `alpha-diverges` | the decision record (`decisions/<date>-<slug>.md`) for a deliberate crystal-alpha difference |
| `alpha-exit`, `alpha-stderr-contains`, `alpha-error-line`, `alpha-error-phase` | crystal-alpha's own expectation for a case with `alpha-diverges`; its stdout goes in `<name>.alpha.stdout` |

### When two compile errors match

A compile error matches when compilation fails at the same line for the same
kind of reason. The kind of reason is the compiler phase that rejected the
program, read from `crystal build --stats`. The message text may differ, so
crystal-alpha can improve its messages freely.

### The 13 language areas

`control_flow`, `blocks_procs_closures`, `exceptions`, `types_generics`,
`modules_structs_classes`, `macros_annotations`, `literals`,
`operators_precedence`, `string_interpolation_heredocs`, `concurrency`,
`lib_fun_c`, `formatter_output`, `syntax_errors`.

The first 95 cases cover control flow. Every one was confirmed on upstream
1.22.2 and 1.22.3 before it joined.

## Running it

The harness is a Crystal program that uses only the standard library. Build it
with crystal-alpha:

```sh
crystal-alpha build --no-debug -o bin/conformance src/cli.cr
```

Run every case against a compiler and write a report with one JSON line per case:

```sh
bin/conformance run --compiler /path/to/bin/crystal --label upstream-1.22.3 --report runs/upstream-1.22.3.jsonl
bin/conformance run --compiler "$(command -v crystal-alpha)" --label crystal-alpha --expectations alpha --report runs/crystal-alpha.jsonl
```

| Option | Meaning |
|---|---|
| `--compiler PATH`, `--label NAME` | the compiler to judge and its name in the report (both required) |
| `--cases DIR` | case root (default `cases`) |
| `--work DIR` | scratch for binaries and compiler caches (default `work`) |
| `--jobs N` | parallel workers (default: the number of cores) |
| `--shard I/N` | run only shard I of N; a case's shard comes from the CRC-32 of its id, so it stays put when cases are added |
| `--expectations upstream\|alpha` | judge by the upstream expectations (default) or by crystal-alpha's |
| `--report FILE` | the JSON lines report (default `report.jsonl`) |
| `--fresh-cache-per-case` | give every case its own compiler cache, to time cold compiles |

`run` exits 0 when every case met its expectation, 1 when any missed, and 2 on
a usage or case-file error.

Compare what two compilers did, whatever the cases expect:

```sh
bin/conformance compare runs/upstream-1.22.3.jsonl runs/crystal-alpha.jsonl
# agree=95 differ=0 one-side=0
```

`compare` exits 0 when both reports hold the same cases and agree on every one,
1 when any case differs or appears in one report only, and 2 when a report
cannot be read or names a case twice.

Run the harness's own specs. They build small cases with `crystal-alpha`, or
with the compiler in `CONFORMANCE_SPEC_COMPILER`, and take about 30 seconds,
because one of them waits out the 20 second program deadline:

```sh
mkdir -p bin
crystal-alpha build --no-debug -o bin/harness_spec spec/*_spec.cr
bin/harness_spec
```

Each program and each compile runs in a process group of its own; at the
deadline the harness kills the whole group, so a program that leaves children
behind still finishes on time.

### Several compilers at once

`scripts/run_matrix.sh` runs the suite against a list of compilers and
compares each report with a reference. `scripts/run_on_studio.sh` runs it on
the Mac Studio against every upstream release in `toolchain/releases.lock`
(1.20.3 to 1.22.3) and crystal-alpha from `$HOME/toolchain`, one report per
compiler, and compares each with the newest release. A release the toolchain
folder lacks is installed by `scripts/install_upstream_crystal.sh`:

```sh
scripts/run_on_studio.sh
# or, on another machine with its own toolchain folder:
TOOLCHAIN=/path/to/toolchain CONFORMANCE_UPSTREAM_VERSIONS="1.22.2 1.22.3" JOBS=4 scripts/run_on_studio.sh
```

`scripts/install_upstream_crystal.sh VERSION DIR` downloads an upstream
release's darwin-universal tarball and extracts it only after its sha256 equals
both `toolchain/releases.lock` and the digest GitHub publishes for the asset.

## CI

`.github/workflows/conformance.yml` runs on macOS (`macos-26`):

- the harness's own specs, built with upstream 1.22.3;
- the suite in 4 shards against upstream 1.22.3 (downloaded and checked as above);
- the suite in 4 shards against a crystal-alpha compiler, judged by the alpha
  expectations. LLVM and its dependencies come from `toolchain/homebrew-bottles.lock`:
  each bottle is downloaded from GHCR by its pinned sha256, checked, and poured
  from the file. By default the compiler is the release the
  `crimson-knight/homebrew-agent-crystal` tap pins at the commit in
  `toolchain/agent-crystal-tap.sha`. Its bottle is checked against the formula's
  sha256, then unpacked into the Cellar and relocated by
  `scripts/install_crystal_alpha_from_tap.sh`, so Homebrew never loads formula
  code from the tap.

The `conformance result` job uploads the agree/differ report as the
`agree-differ-report` artifact. It fails when a harness spec fails or any shard
misses an expectation.

crystal-alpha's own CI runs the same workflow against the compiler its pull
request builds. It calls the workflow pinned to a commit of this repository and
hands over that compiler as an archive built earlier in the same run:

```yaml
jobs:
  conformance:
    needs: build
    uses: crimson-knight/crystal-conformance/.github/workflows/conformance.yml@<full commit sha>
    with:
      suite_sha: <the same full commit sha>
      alpha_compiler_archive_artifact: <artifact holding one .tar.gz>
      alpha_compiler_archive_sha256: <sha256 of that .tar.gz>
      alpha_compiler_path_in_archive: <path of the compiler inside it, for example crystal/bin/crystal>
```

The archive is laid out like an upstream release tarball: the compiler at
`alpha_compiler_path_in_archive` runs as it is and finds its own standard
library. `alpha_compiler_archive_url` takes an https URL in place of the
artifact. The workflow checks the archive's sha256 before extracting it.
Without these inputs, a call judges the tap's pinned release.

## Layout

```
cases/<area>/<form>/<name>.cr     the program and its header
cases/<area>/<form>/<name>.stdout expected stdout (and <name>.alpha.stdout for a divergence)
src/                              the harness: conformance run, conformance compare
spec/                             specs for the harness
scripts/                          run_matrix.sh, run_on_studio.sh, and the install scripts CI uses
toolchain/releases.lock           upstream tarballs and their sha256
toolchain/homebrew-bottles.lock   the Homebrew bottles crystal-alpha runs on, and their sha256
toolchain/agent-crystal-tap.sha   the tap commit CI installs crystal-alpha from
decisions/                        adopt-or-diverge records, one per upstream behavior change
```

## License

Apache License 2.0. See [LICENSE](LICENSE).
