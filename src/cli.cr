require "option_parser"
require "./conformance"

# Command line: `conformance run ...` and `conformance compare LEFT RIGHT`.
module Conformance::CommandLine
  USAGE = <<-TEXT
    usage: conformance run --compiler PATH --label NAME [--cases DIR] [--work DIR] [--jobs N]
                           [--shard I/N] [--expectations upstream|alpha] [--report FILE]
                           [--fresh-cache-per-case]
           conformance compare LEFT.jsonl RIGHT.jsonl
    TEXT

  def self.run_suite(arguments : Array(String)) : Int32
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

    list_of_cases = shard.select_cases(ConformanceCase.list_under(case_root))
    started_at = Time.instant
    list_of_outcomes = RunSuiteAgainstCompiler.new(list_of_cases, compiler_path, compiler_label,
      work_directory, worker_count, report_path, expectation_set, fresh_cache_per_case).perform
    wall_seconds = (Time.instant - started_at).total_seconds
    list_of_failures = list_of_outcomes.reject(&.passed?)
    list_of_failures.each do |failed|
      STDOUT.puts "FAIL #{failed.case_id}: #{failed.reason_for_failure} #{failed.first_compiler_error_line}".rstrip
    end
    STDOUT.puts summary_line(compiler_label, shard, expectation_set, worker_count, fresh_cache_per_case,
      list_of_outcomes, list_of_failures.size, wall_seconds)
    list_of_failures.empty? ? 0 : 1
  end

  def self.compare(arguments : Array(String)) : Int32
    raise Error.new("usage: conformance compare LEFT.jsonl RIGHT.jsonl") unless arguments.size == 2
    comparison = CompareTwoReports.new(arguments[0], arguments[1]).perform
    comparison.list_of_differences.each do |difference|
      STDOUT.puts "DIFF #{difference.case_id}"
      STDOUT.puts "  #{difference.left.compiler_label}: #{difference.left.observed_signature}"
      STDOUT.puts "  #{difference.right.compiler_label}: #{difference.right.observed_signature}"
    end
    comparison.list_of_case_ids_in_one_report_only.each { |case_id| STDOUT.puts "ONLY-ONE-SIDE #{case_id}" }
    STDOUT.puts "agree=#{comparison.agreeing_case_count} differ=#{comparison.list_of_differences.size} " \
                "one-side=#{comparison.list_of_case_ids_in_one_report_only.size}"
    comparison.list_of_differences.empty? ? 0 : 1
  end

  private def self.summary_line(compiler_label : String, shard : CaseShard, expectation_set : ExpectationSet,
                                worker_count : Int32, fresh_cache_per_case : Bool,
                                list_of_outcomes : Array(CaseOutcome), failure_count : Int32,
                                wall_seconds : Float64) : String
    case_count = list_of_outcomes.size
    seconds_per_case = case_count.zero? ? 0.0 : wall_seconds / case_count
    "#{compiler_label}: #{case_count - failure_count}/#{case_count} pass, shard=#{shard}, " \
    "expectations=#{expectation_set.to_s.downcase}, jobs=#{worker_count}, " \
    "fresh_cache_per_case=#{fresh_cache_per_case}, wall=#{wall_seconds.round(2)}s, " \
    "compile=#{list_of_outcomes.sum(&.compile_seconds).round(2)}s, " \
    "run=#{list_of_outcomes.sum(&.run_seconds).round(2)}s, wall/case=#{seconds_per_case.round(3)}s"
  end
end

# A copy of this executable started by RunProcessWithDeadline becomes the
# command it was asked to run, in a process group of its own.
Conformance::StartInOwnProcessGroup.exec_if_requested

subcommand = ARGV.shift?
exit_code = begin
  case subcommand
  when "run"     then Conformance::CommandLine.run_suite(ARGV)
  when "compare" then Conformance::CommandLine.compare(ARGV)
  else
    STDERR.puts Conformance::CommandLine::USAGE
    2
  end
rescue error : Conformance::Error | OptionParser::Exception | JSON::ParseException | File::Error
  STDERR.puts "conformance: #{error.message}"
  2
end
exit exit_code
