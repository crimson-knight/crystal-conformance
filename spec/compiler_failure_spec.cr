require "./spec_helper"

# Stats output captured from `crystal build --no-codegen --stats` (1.22.2 and
# crystal-alpha print the same shape): finished phases end in a timing, and the
# phase that failed is left as its name followed by a carriage return.
private SEMANTIC_FAILURE_STATS = "Parse:                             Parse:                             00:00:00.000030958 (   3.00MB)\n" \
                                 "Semantic (top level):             Semantic (top level):              00:00:00.267108458 ( 117.70MB)\n" \
                                 "Semantic (main):                  \r                                  "

private PARSE_FAILURE_STATS = "Parse:                            \r                                  "

private SEMANTIC_FAILURE_STDERR = <<-TEXT
  Showing last frame. Use --error-trace for full trace.

  In /tmp/work/worker0/program.cr:10:3

   10 | x.foo
          ^--
  Error: undefined method 'foo' for Int32
  TEXT

describe Conformance::CompilerFailure do
  describe ".phase_from_stats" do
    it "returns the phase that was running when the compiler stopped" do
      Conformance::CompilerFailure.phase_from_stats(SEMANTIC_FAILURE_STATS).should eq("semantic-main")
      Conformance::CompilerFailure.phase_from_stats(PARSE_FAILURE_STATS).should eq("parse")
    end

    it "returns an empty string when no phase was printed" do
      Conformance::CompilerFailure.phase_from_stats("").should eq("")
    end
  end

  describe ".location_from" do
    it "returns the line number for an error in the program" do
      Conformance::CompilerFailure.location_from(SEMANTIC_FAILURE_STDERR, "/tmp/work/worker0/program.cr").should eq("10")
    end

    it "returns the standard library path and line for an error inside it" do
      output = "In /opt/crystal/share/crystal/src/array.cr:42:5\n\nError: boom\n"
      Conformance::CompilerFailure.location_from(output, "/tmp/work/program.cr").should eq("src/array.cr:42")
    end

    it "returns an empty string when the output names no location" do
      Conformance::CompilerFailure.location_from("Error: no target\n", "/tmp/program.cr").should eq("")
    end
  end

  describe ".read" do
    it "reads phase, location, and message from one build" do
      compiled = Conformance::ProcessResult.new(exit_code: 1, stdout: SEMANTIC_FAILURE_STATS,
        stderr: SEMANTIC_FAILURE_STDERR, seconds: 0.5, timed_out: false)
      failure = Conformance::CompilerFailure.read(compiled, "/tmp/work/worker0/program.cr")
      failure.phase.should eq("semantic-main")
      failure.location.should eq("10")
      failure.message.should eq("Error: undefined method 'foo' for Int32")
    end

    it "finds the location when stderr starts right after the unfinished stats line" do
      compiled = Conformance::ProcessResult.new(exit_code: 1, stdout: PARSE_FAILURE_STATS,
        stderr: "In /tmp/work/program.cr:12:1\n\n 12 | elsif false\n     ^\nError: expecting identifier 'end', not 'elsif'\n",
        seconds: 0.1, timed_out: false)
      failure = Conformance::CompilerFailure.read(compiled, "/tmp/work/program.cr")
      failure.phase.should eq("parse")
      failure.location.should eq("12")
      failure.message.should eq("Error: expecting identifier 'end', not 'elsif'")
    end
  end
end

describe Conformance::CaseOutcome do
  describe "#observed_signature" do
    it "uses stdout and exit code for a program that compiled" do
      outcome = Conformance::CaseOutcome.new(case_id: "a", compiler_label: "x", kind: "run", verdict: "pass",
        program_exit_code: 0, observed_stdout: "hi\n")
      outcome.observed_signature.should eq(%(exit=0 stdout="hi\\n"))
    end

    it "uses phase and location, not message text, for a compile failure" do
      upstream = Conformance::CaseOutcome.new(case_id: "a", compiler_label: "upstream", kind: "compile_error",
        verdict: "pass", compile_exit_code: 1, first_compiler_error_line: "Error: invalid break",
        compile_error_phase: "semantic-main", compile_error_location: "10")
      reworded = Conformance::CaseOutcome.new(case_id: "a", compiler_label: "alpha", kind: "compile_error",
        verdict: "pass", compile_exit_code: 1, first_compiler_error_line: "Error: `break` is not inside a loop",
        compile_error_phase: "semantic-main", compile_error_location: "10")
      upstream.observed_signature.should eq(reworded.observed_signature)
      upstream.observed_signature.should eq("compile_failed phase=semantic-main at=10")
    end
  end
end
