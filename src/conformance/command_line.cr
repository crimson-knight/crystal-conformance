require "option_parser"

module Conformance
  # The options of `conformance run`, read from its command line.
  record RunOptions,
    compiler_path : String,
    compiler_label : String,
    case_root : String = "cases",
    work_directory : String = "work",
    worker_count : Int32 = 1,
    report_path : String = "report.jsonl",
    shard : CaseShard = CaseShard.whole_suite,
    expectation_set : ExpectationSet = ExpectationSet::Upstream,
    fresh_cache_per_case : Bool = false

  # Command line: `conformance run ...` and `conformance compare LEFT RIGHT`.
  #
  # Exit codes: 0 when every case met its expectation (`run`) or the reports
  # agree on every case (`compare`), 1 when any case missed or differs, and 2
  # on a usage, case-file, or report error.
  module CommandLine
    USAGE = <<-TEXT
      usage: conformance run --compiler PATH --label NAME [--cases DIR] [--work DIR] [--jobs N]
                             [--shard I/N] [--expectations upstream|alpha] [--report FILE]
                             [--fresh-cache-per-case]
             conformance compare LEFT.jsonl RIGHT.jsonl
      TEXT

    # Runs the subcommand named first in *arguments* and returns the exit code.
    def self.main(arguments : Array(String), output : IO = STDOUT, error_output : IO = STDERR) : Int32
      subcommand = arguments.first?
      remaining_arguments = arguments.skip(1)
      case subcommand
      when "run"     then run_suite(remaining_arguments, output)
      when "compare" then compare(remaining_arguments, output)
      else
        error_output.puts USAGE
        2
      end
    rescue error : Error | OptionParser::Exception | JSON::ParseException | File::Error
      error_output.puts "conformance: #{error.message}"
      2
    end

    # Reads the options of `conformance run`, raising `Conformance::Error` on
    # a missing, unknown, or out-of-range option.
    def self.parse_run_options(arguments : Array(String)) : RunOptions
      compiler_path = ""
      compiler_label = ""
      case_root = "cases"
      work_directory = "work"
      worker_count = System.cpu_count.to_i
      report_path = "report.jsonl"
      shard = CaseShard.whole_suite
      expectation_set = ExpectationSet::Upstream
      fresh_cache_per_case = false
      OptionParser.parse(arguments) do |parser|
        parser.on("--compiler PATH", "compiler binary to judge") { |value| compiler_path = value }
        parser.on("--label NAME", "name of this compiler in the report") { |value| compiler_label = value }
        parser.on("--cases DIR", "case root (default cases)") { |value| case_root = value }
        parser.on("--work DIR", "scratch for binaries and caches (default work)") { |value| work_directory = value }
        parser.on("--jobs N", "parallel workers (default: cpu count)") do |value|
          worker_count = value.to_i? || raise Error.new("--jobs expects a whole number, not #{value.inspect}")
        end
        parser.on("--shard I/N", "run only shard I of N stable slices (default 1/1)") { |value| shard = CaseShard.parse(value) }
        parser.on("--expectations SET", "upstream (default) or alpha: which expectations to judge by") do |value|
          expectation_set = ExpectationSet.parse?(value) || raise Error.new("--expectations expects upstream or alpha, not #{value.inspect}")
        end
        parser.on("--fresh-cache-per-case", "give every case its own compiler cache (cold timing)") { fresh_cache_per_case = true }
        parser.on("--report FILE", "JSON lines report (default report.jsonl)") { |value| report_path = value }
        parser.invalid_option { |option| raise Error.new("unknown option #{option}") }
      end
      raise Error.new("--compiler and --label are required") if compiler_path.empty? || compiler_label.empty?
      raise Error.new("--jobs must be at least 1") if worker_count < 1
      RunOptions.new(compiler_path: compiler_path, compiler_label: compiler_label, case_root: case_root,
        work_directory: work_directory, worker_count: worker_count, report_path: report_path, shard: shard,
        expectation_set: expectation_set, fresh_cache_per_case: fresh_cache_per_case)
    end

    # Runs `conformance run` and returns 0 when every case passed, 1 otherwise.
    def self.run_suite(arguments : Array(String), output : IO = STDOUT) : Int32
      options = parse_run_options(arguments)
      list_of_cases = options.shard.select_cases(ConformanceCase.list_under(options.case_root))
      started_at = Time.instant
      list_of_outcomes = RunSuiteAgainstCompiler.new(list_of_cases, options.compiler_path, options.compiler_label,
        options.work_directory, options.worker_count, options.report_path, options.expectation_set,
        options.fresh_cache_per_case).perform
      wall_seconds = (Time.instant - started_at).total_seconds
      list_of_failures = list_of_outcomes.reject(&.passed?)
      list_of_failures.each do |failed|
        output.puts "FAIL #{failed.case_id}: #{failed.reason_for_failure} #{failed.first_compiler_error_line}".rstrip
      end
      output.puts summary_line(options, list_of_outcomes, list_of_failures.size, wall_seconds)
      list_of_failures.empty? ? 0 : 1
    end

    # Runs `conformance compare` and returns 0 when both reports hold the same
    # cases and agree on every one, 1 otherwise.
    def self.compare(arguments : Array(String), output : IO = STDOUT) : Int32
      raise Error.new("usage: conformance compare LEFT.jsonl RIGHT.jsonl") unless arguments.size == 2
      comparison = CompareTwoReports.new(arguments[0], arguments[1]).perform
      comparison.list_of_differences.each do |difference|
        output.puts "DIFF #{difference.case_id}"
        output.puts "  #{difference.left.compiler_label}: #{difference.left.observed_signature}"
        output.puts "  #{difference.right.compiler_label}: #{difference.right.observed_signature}"
      end
      comparison.list_of_case_ids_in_one_report_only.each { |case_id| output.puts "ONLY-ONE-SIDE #{case_id}" }
      output.puts "agree=#{comparison.agreeing_case_count} differ=#{comparison.list_of_differences.size} " \
                  "one-side=#{comparison.list_of_case_ids_in_one_report_only.size}"
      comparison.list_of_differences.empty? && comparison.list_of_case_ids_in_one_report_only.empty? ? 0 : 1
    end

    private def self.summary_line(options : RunOptions, list_of_outcomes : Array(CaseOutcome),
                                  failure_count : Int32, wall_seconds : Float64) : String
      case_count = list_of_outcomes.size
      seconds_per_case = case_count.zero? ? 0.0 : wall_seconds / case_count
      "#{options.compiler_label}: #{case_count - failure_count}/#{case_count} pass, shard=#{options.shard}, " \
      "expectations=#{options.expectation_set.to_s.downcase}, jobs=#{options.worker_count}, " \
      "fresh_cache_per_case=#{options.fresh_cache_per_case}, wall=#{wall_seconds.round(2)}s, " \
      "compile=#{list_of_outcomes.sum(&.compile_seconds).round(2)}s, " \
      "run=#{list_of_outcomes.sum(&.run_seconds).round(2)}s, wall/case=#{seconds_per_case.round(3)}s"
    end
  end
end
