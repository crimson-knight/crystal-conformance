#!/usr/bin/env bash
# Runs the whole suite against several compilers, one after another, and
# compares each compiler's report with the reference compiler's.
#
# Usage:
#   scripts/run_matrix.sh --build-with COMPILER --jobs N --reports DIR --reference LABEL \
#     LABEL=COMPILER [LABEL=COMPILER ...]
#
#   --build-with  compiler that builds the harness (the house toolchain: crystal-alpha)
#   --jobs        parallel workers per compiler
#   --reports     folder for the reports; it gets, per compiler, <label>.jsonl (one line
#                 per case) and <label>.log (the run's FAIL lines and summary), and, per
#                 compiler other than the reference, compare-<reference>-vs-<label>.txt
#   --reference   label of the compiler every other report is compared with
#   LABEL=COMPILER  a compiler binary and the label it carries in the reports; a label
#                 that starts with crystal-alpha is judged by the alpha expectations
#
# Exits 0 when every compiler met every expectation, 1 otherwise. Every compiler
# runs even when an earlier one fails.
set -euo pipefail

repository_root="$(cd "$(dirname "$0")/.." && pwd)"
harness_compiler="" worker_count="" report_directory="" reference_label=""
list_of_pairs=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --build-with) harness_compiler="$2"; shift 2 ;;
    --jobs) worker_count="$2"; shift 2 ;;
    --reports) report_directory="$2"; shift 2 ;;
    --reference) reference_label="$2"; shift 2 ;;
    *=*) list_of_pairs+=("$1"); shift ;;
    *) echo "run_matrix: unknown argument $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$harness_compiler" || -z "$worker_count" || -z "$report_directory" || -z "$reference_label" || ${#list_of_pairs[@]} -eq 0 ]]; then
  sed -n '2,20p' "$0" >&2
  exit 2
fi

for pair in "${list_of_pairs[@]}"; do
  compiler_path="${pair#*=}"
  if [[ ! -x "$compiler_path" ]]; then
    echo "run_matrix: compiler for ${pair%%=*} is missing or not executable: $compiler_path" >&2
    exit 2
  fi
done

mkdir -p "$report_directory" "$repository_root/bin"
report_directory="$(cd "$report_directory" && pwd)"
work_directory="$report_directory/work"
harness="$repository_root/bin/conformance"
echo "== building the harness with $("$harness_compiler" --version | head -1)"
"$harness_compiler" build --no-debug -o "$harness" "$repository_root/src/cli.cr"

summary_path="$report_directory/summary.txt"
: > "$summary_path"
overall_status=0
for pair in "${list_of_pairs[@]}"; do
  label="${pair%%=*}" compiler_path="${pair#*=}"
  expectation_set=upstream
  [[ "$label" == crystal-alpha* ]] && expectation_set=alpha
  version_line="$("$compiler_path" --version | head -1)"
  echo "== $label ($version_line), expectations=$expectation_set, jobs=$worker_count"
  run_status=0
  "$harness" run --compiler "$compiler_path" --label "$label" --cases "$repository_root/cases" \
    --work "$work_directory" --jobs "$worker_count" --expectations "$expectation_set" \
    --report "$report_directory/$label.jsonl" > "$report_directory/$label.log" || run_status=$?
  cat "$report_directory/$label.log"
  echo "$version_line | $(tail -1 "$report_directory/$label.log")" >> "$summary_path"
  [[ $run_status -eq 0 ]] || overall_status=1
done

for pair in "${list_of_pairs[@]}"; do
  label="${pair%%=*}"
  [[ "$label" == "$reference_label" ]] && continue
  comparison_path="$report_directory/compare-$reference_label-vs-$label.txt"
  "$harness" compare "$report_directory/$reference_label.jsonl" "$report_directory/$label.jsonl" \
    > "$comparison_path" || true
  echo "compare $reference_label vs $label: $(tail -1 "$comparison_path")" | tee -a "$summary_path"
done

rm -rf "$work_directory"
echo "== reports in $report_directory"
exit $overall_status
