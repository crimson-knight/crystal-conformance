module Conformance
  # What one compiler did with one case, as one JSON line of a report.
  struct CaseOutcome
    include JSON::Serializable

    getter case_id : String
    getter compiler_label : String
    getter kind : String
    getter verdict : String
    getter reason_for_failure : String = ""
    getter compile_seconds : Float64 = 0.0
    getter run_seconds : Float64 = 0.0
    getter compile_exit_code : Int32 = 0
    getter program_exit_code : Int32? = nil
    getter observed_stdout : String = ""
    # The compiler's own message, kept for people; it is never compared.
    getter first_compiler_error_line : String = ""
    # The compiler phase that rejected the program, for example `semantic-main`.
    getter compile_error_phase : String = ""
    # The line of the case that the error points at, or a standard library path and line.
    getter compile_error_location : String = ""

    def initialize(@case_id, @compiler_label, @kind, @verdict, @reason_for_failure = "",
                   @compile_seconds = 0.0, @run_seconds = 0.0, @compile_exit_code = 0,
                   @program_exit_code = nil, @observed_stdout = "", @first_compiler_error_line = "",
                   @compile_error_phase = "", @compile_error_location = "")
    end

    # Returns whether the compiler met the case's expectation.
    def passed? : Bool
      verdict == "pass"
    end

    # Returns whether the harness itself could not run the case.
    def harness_error? : Bool
      verdict == "harness_error"
    end

    # The observable behavior two compilers must share, whatever the
    # expectation says. A compile failure is the phase and location only, so a
    # reworded message is not a difference. A harness error observed nothing;
    # `CompareTwoReports` never counts it as agreement.
    def observed_signature : String
      if harness_error?
        "harness_error: #{reason_for_failure}"
      elsif kind == "compile_error" || compile_exit_code != 0
        "compile_failed phase=#{compile_error_phase} at=#{compile_error_location}"
      else
        "exit=#{program_exit_code} stdout=#{observed_stdout.inspect}"
      end
    end
  end
end
