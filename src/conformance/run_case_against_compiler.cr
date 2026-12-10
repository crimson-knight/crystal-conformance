module Conformance
  # Compiles one case with one compiler, runs it when the case expects a run,
  # and judges the result against the expectation the compiler is held to.
  struct RunCaseAgainstCompiler
    COMPILE_DEADLINE = 300.seconds
    PROGRAM_DEADLINE = 20.seconds

    @staged_source_path : String?

    def initialize(@conformance_case : ConformanceCase, @compiler_path : String,
                   @compiler_label : String, @work_directory : String,
                   @expectation_set : ExpectationSet = ExpectationSet::Upstream,
                   @fresh_cache_per_case : Bool = false,
                   @compile_deadline : Time::Span = COMPILE_DEADLINE)
    end

    # Judges the case and returns what the compiler did with it.
    def perform : CaseOutcome
      if @conformance_case.kind.compile_error?
        judge_compile_error
      else
        judge_run
      end
    end

    private def expectation : CaseExpectation
      @conformance_case.expectation_for(@expectation_set)
    end

    private def judge_compile_error : CaseOutcome
      compiled = compile(["build", "--no-codegen", "--no-color", "--stats", staged_source_path])
      failure = CompilerFailure.read(compiled, staged_source_path)
      expected_line = expectation.error_line.to_s
      expected_phase = expectation.error_phase
      reason = if compiled.timed_out
                 "compile timed out after #{@compile_deadline.total_seconds.to_i}s"
               elsif compiled.exit_code == 0
                 "compiled cleanly; expected a #{expected_phase} error at line #{expected_line}"
               elsif failure.phase != expected_phase
                 "failed in phase #{failure.phase.inspect}, expected #{expected_phase.inspect}"
               elsif failure.location != expected_line
                 "failed at #{failure.location.inspect}, expected line #{expected_line}"
               else
                 ""
               end
      outcome(reason, compiled, failure: failure)
    end

    private def judge_run : CaseOutcome
      binary_path = staged_source_path.rchop(".cr")

      compiled = compile(["build", "--no-color", "--stats", "-o", binary_path, staged_source_path])
      if compiled.timed_out
        return outcome("compile timed out after #{@compile_deadline.total_seconds.to_i}s", compiled)
      end
      unless compiled.exit_code == 0
        return outcome("did not compile", compiled, failure: CompilerFailure.read(compiled, staged_source_path))
      end
      ran = RunProcessWithDeadline.new(binary_path, Array(String).new, PROGRAM_DEADLINE).perform
      File.delete?(binary_path)
      File.delete?(binary_path + ".dwarf")
      outcome(reason_for_run_failure(ran), compiled, ran)
    end

    private def reason_for_run_failure(ran : ProcessResult) : String
      expected_stderr = expectation.stderr_contains
      return "program timed out" if ran.timed_out
      return "exit code #{ran.exit_code}, expected #{expectation.expected_exit_code}" if ran.exit_code != expectation.expected_exit_code
      return "stdout differs" if ran.stdout != expectation.expected_stdout
      return "stderr lacks #{expected_stderr.inspect}" if expected_stderr && !ran.stderr.includes?(expected_stderr)
      ""
    end

    # Copies the case to a path that stays the same for every case this worker
    # runs (or, with a fresh cache per case, to a path unique to the case).
    # The compiler keys its cache folder by source path, so a stable path lets
    # one case reuse the object files the previous case built for the prelude.
    # Error lines count from the top of the case file, header included,
    # because the copy is byte for byte.
    private def staged_source_path : String
      @staged_source_path ||= begin
        file_stem = @fresh_cache_per_case ? @conformance_case.case_id.gsub('/', "__") : "program"
        staged_path = File.expand_path(File.join(@work_directory, "#{file_stem}.cr"))
        Dir.mkdir_p(@work_directory)
        File.copy(@conformance_case.source_path, staged_path)
        staged_path
      end
    end

    private def compile(list_of_arguments : Array(String)) : ProcessResult
      environment = {"CRYSTAL_CACHE_DIR" => File.join(@work_directory, "cache")}
      RunProcessWithDeadline.new(@compiler_path, list_of_arguments, @compile_deadline, environment).perform
    end

    private def outcome(reason : String, compiled : ProcessResult, ran : ProcessResult? = nil,
                        failure : CompilerFailure? = nil) : CaseOutcome
      CaseOutcome.new(
        case_id: @conformance_case.case_id,
        compiler_label: @compiler_label,
        kind: @conformance_case.kind.to_s.underscore,
        verdict: reason.empty? ? "pass" : "fail",
        reason_for_failure: reason,
        compile_seconds: compiled.seconds,
        run_seconds: ran ? ran.seconds : 0.0,
        compile_exit_code: compiled.exit_code,
        program_exit_code: ran ? ran.exit_code : nil,
        observed_stdout: ran ? ran.stdout : "",
        first_compiler_error_line: failure ? failure.message : "",
        compile_error_phase: failure ? failure.phase : "",
        compile_error_location: failure ? failure.location : "",
      )
    end
  end
end
