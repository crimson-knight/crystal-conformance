module Conformance
  # Runs every case against one compiler with a fixed number of parallel
  # workers and writes one JSON line per case to the report.
  struct RunSuiteAgainstCompiler
    def initialize(@list_of_cases : Array(ConformanceCase), @compiler_path : String,
                   @compiler_label : String, @work_directory : String, @worker_count : Int32,
                   @report_path : String, @expectation_set : ExpectationSet = ExpectationSet::Upstream,
                   @fresh_cache_per_case : Bool = false)
    end

    # Runs the cases, writes the report, and returns the outcomes sorted by case id.
    def perform : Array(CaseOutcome)
      pending_cases = Channel(ConformanceCase).new(@list_of_cases.size)
      @list_of_cases.each { |conformance_case| pending_cases.send(conformance_case) }
      pending_cases.close
      finished_outcomes = Channel(CaseOutcome).new(@list_of_cases.size)
      @worker_count.times do |worker_number|
        worker_directory = File.join(@work_directory, @compiler_label, "worker#{worker_number}")
        spawn do
          while conformance_case = pending_cases.receive?
            finished_outcomes.send(run_one_case(conformance_case, worker_directory))
          end
        end
      end
      list_of_outcomes = Array(CaseOutcome).new(@list_of_cases.size) { finished_outcomes.receive }
      list_of_outcomes.sort_by!(&.case_id)
      Dir.mkdir_p(File.dirname(File.expand_path(@report_path)))
      File.open(@report_path, "w") do |report|
        list_of_outcomes.each { |finished| report.puts(finished.to_json) }
      end
      list_of_outcomes
    end

    # A case the harness itself cannot run still yields an outcome, so one bad
    # case never stops the workers or hides the rest of the report. Every
    # exception is caught here: a worker that died without sending an outcome
    # would leave `perform` waiting forever.
    private def run_one_case(conformance_case : ConformanceCase, worker_directory : String) : CaseOutcome
      RunCaseAgainstCompiler.new(conformance_case, @compiler_path, @compiler_label, worker_directory,
        @expectation_set, @fresh_cache_per_case).perform
    rescue error : Exception
      CaseOutcome.new(case_id: conformance_case.case_id, compiler_label: @compiler_label,
        kind: conformance_case.kind.to_s.underscore, verdict: "harness_error",
        reason_for_failure: "#{error.class}: #{error.message}")
    end
  end
end
