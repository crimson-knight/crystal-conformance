require "./spec_helper"

# One work folder for every judging spec, so each build reuses the compiler
# cache the previous one filled.
private SPEC_WORK_DIRECTORY = File.join(Dir.tempdir, "conformance_spec_work")

private def run_header(extra : String = "") : String
  header = "# conformance-case: control_flow/spec/sample\n# kind: run\n# source: hand\n" \
           "# area: control_flow\n# confirmed: 1.22.3"
  extra.empty? ? header : "#{header}\n#{extra}"
end

private def error_header(line : Int32, phase : String) : String
  "# conformance-case: control_flow/spec/sample\n# kind: compile_error\n# source: hand\n" \
  "# area: control_flow\n# confirmed: 1.22.3\n# error-line: #{line}\n# error-phase: #{phase}"
end

# Writes one case, judges it with the spec compiler, and returns the outcome.
private def judge(header : String, body : String, sidecars : Hash(String, String) = {} of String => String,
                  expectation_set : Conformance::ExpectationSet = Conformance::ExpectationSet::Upstream) : Conformance::CaseOutcome
  outcome = nil
  with_scratch_directory do |root|
    path = write_case(root, "control_flow/spec/sample.cr", header, sidecars, body)
    conformance_case = Conformance::ConformanceCase.from_file(path)
    outcome = Conformance::RunCaseAgainstCompiler.new(conformance_case, SPEC_COMPILER, "spec",
      SPEC_WORK_DIRECTORY, expectation_set).perform
  end
  outcome || raise "the case was not judged"
end

# The line the body starts on: the header's line count plus one.
private def body_line(header : String) : Int32
  header.lines.size + 1
end

describe Conformance::RunCaseAgainstCompiler do
  describe "#perform" do
    it "passes a run case whose stdout and exit code match" do
      outcome = judge(run_header, %(puts "yes"), {".stdout" => "yes\n"})
      outcome.reason_for_failure.should eq("")
      outcome.passed?.should be_true
    end

    it "fails a run case whose stdout differs" do
      outcome = judge(run_header, %(puts "yes"), {".stdout" => "no\n"})
      outcome.passed?.should be_false
      outcome.reason_for_failure.should eq("stdout differs")
      outcome.observed_stdout.should eq("yes\n")
    end

    it "fails a run case whose exit code differs" do
      outcome = judge(run_header("# exit: 0"), "exit 3")
      outcome.passed?.should be_false
      outcome.reason_for_failure.should eq("exit code 3, expected 0")
    end

    it "fails a run case whose stderr lacks the expected text" do
      outcome = judge(run_header("# stderr-contains: warning"), %(STDERR.puts "notice"))
      outcome.passed?.should be_false
      outcome.reason_for_failure.should eq(%(stderr lacks "warning"))
    end

    it "fails a run case that does not compile" do
      outcome = judge(run_header, "undefined_call_here")
      outcome.passed?.should be_false
      outcome.reason_for_failure.should eq("did not compile")
      outcome.compile_error_phase.should eq("semantic-main")
    end

    it "passes a compile error at the expected line and phase" do
      header = error_header(line: 8, phase: "semantic-main")
      outcome = judge(header, "break")
      outcome.reason_for_failure.should eq("")
      outcome.compile_error_location.should eq(body_line(header).to_s)
    end

    it "fails a compile error in another phase" do
      outcome = judge(error_header(line: 8, phase: "parse"), "break")
      outcome.passed?.should be_false
      outcome.reason_for_failure.should eq(%(failed in phase "semantic-main", expected "parse"))
    end

    it "fails a compile error at another line" do
      outcome = judge(error_header(line: 7, phase: "semantic-main"), "break")
      outcome.passed?.should be_false
      outcome.reason_for_failure.should eq(%(failed at "8", expected line 7))
    end

    it "fails a compile_error case that compiles cleanly" do
      outcome = judge(error_header(line: 8, phase: "semantic-main"), "puts 1")
      outcome.passed?.should be_false
      outcome.reason_for_failure.should eq("compiled cleanly; expected a semantic-main error at line 8")
    end

    it "judges crystal-alpha by the alpha expectation of a divergent case" do
      header = run_header("# alpha-diverges: 2026-12-09-spec")
      sidecars = {".stdout" => "upstream\n", ".alpha.stdout" => "yes\n"}
      judge(header, %(puts "yes"), sidecars, Conformance::ExpectationSet::Alpha).passed?.should be_true
      judge(header, %(puts "yes"), sidecars, Conformance::ExpectationSet::Upstream).passed?.should be_false
    end

    it "stops a program at the deadline even when a child it started holds the output open" do
      marker_seconds = "45.#{Random.rand(100_000..999_999)}"
      body = %(Process.new("/bin/sleep", ["#{marker_seconds}"], output: Process::Redirect::Inherit, error: Process::Redirect::Inherit)\nsleep 1000.seconds)
      started_at = Time.instant
      outcome = judge(run_header, body)
      elapsed = Time.instant - started_at
      outcome.reason_for_failure.should eq("program timed out")
      outcome.run_seconds.should be < 22.0
      elapsed.should be < 40.seconds
      Process.run("/usr/bin/pgrep", ["-f", "sleep #{marker_seconds}"]).success?.should be_false
    end
  end
end

# Writes a stand-in compiler that sleeps past any short deadline and returns its path.
private def write_sleeping_compiler(root : String) : String
  path = File.join(root, "sleeping_compiler")
  File.write(path, "#!/bin/sh\nsleep 30\n")
  File.chmod(path, 0o755)
  path
end

describe Conformance::RunCaseAgainstCompiler do
  describe "#perform with a compiler that outlives the compile deadline" do
    it "reports a run case's compile as timed out" do
      with_scratch_directory do |root|
        path = write_case(root, "control_flow/spec/sample.cr", run_header, {".stdout" => "yes\n"}, %(puts "yes"))
        outcome = Conformance::RunCaseAgainstCompiler.new(Conformance::ConformanceCase.from_file(path),
          write_sleeping_compiler(root), "spec", File.join(root, "work"), compile_deadline: 1.second).perform
        outcome.verdict.should eq("fail")
        outcome.reason_for_failure.should eq("compile timed out after 1s")
      end
    end

    it "reports a compile_error case's compile as timed out, not as a wrong phase" do
      with_scratch_directory do |root|
        path = write_case(root, "control_flow/spec/sample.cr", error_header(7, "semantic-main"), body: "break")
        outcome = Conformance::RunCaseAgainstCompiler.new(Conformance::ConformanceCase.from_file(path),
          write_sleeping_compiler(root), "spec", File.join(root, "work"), compile_deadline: 1.second).perform
        outcome.verdict.should eq("fail")
        outcome.reason_for_failure.should eq("compile timed out after 1s")
      end
    end
  end
end

describe Conformance::RunProcessWithDeadline do
  describe "#perform" do
    it "returns the exit code and both outputs of a process that finishes" do
      result = Conformance::RunProcessWithDeadline.new("/bin/sh", ["-c", "echo out; echo err >&2; exit 4"], 10.seconds).perform
      result.timed_out.should be_false
      result.exit_code.should eq(4)
      result.stdout.should eq("out\n")
      result.stderr.should eq("err\n")
    end

    it "kills the whole process group at the deadline" do
      marker_seconds = "45.#{Random.rand(100_000..999_999)}"
      result = Conformance::RunProcessWithDeadline.new("/bin/sh", ["-c", "/bin/sleep #{marker_seconds} & wait"], 1.second).perform
      result.timed_out.should be_true
      result.seconds.should be < 8.0
      Process.run("/usr/bin/pgrep", ["-f", "sleep #{marker_seconds}"]).success?.should be_false
    end
  end
end

describe Conformance::CompareTwoReports do
  describe "#perform" do
    it "reports a case whose two compilers behaved differently, and counts the rest as agreeing" do
      with_scratch_directory do |root|
        left_path = File.join(root, "left.jsonl")
        right_path = File.join(root, "right.jsonl")
        File.write(left_path, %({"case_id":"a","compiler_label":"upstream","kind":"run","verdict":"pass","program_exit_code":0,"observed_stdout":"1\\n"}\n) +
                              %({"case_id":"b","compiler_label":"upstream","kind":"run","verdict":"pass","program_exit_code":0,"observed_stdout":"2\\n"}\n) +
                              %({"case_id":"c","compiler_label":"upstream","kind":"run","verdict":"pass","program_exit_code":0,"observed_stdout":""}\n))
        File.write(right_path, %({"case_id":"a","compiler_label":"alpha","kind":"run","verdict":"pass","program_exit_code":0,"observed_stdout":"1\\n"}\n) +
                               %({"case_id":"b","compiler_label":"alpha","kind":"run","verdict":"fail","program_exit_code":0,"observed_stdout":"3\\n"}\n) +
                               %({"case_id":"d","compiler_label":"alpha","kind":"run","verdict":"pass","program_exit_code":0,"observed_stdout":""}\n))
        comparison = Conformance::CompareTwoReports.new(left_path, right_path).perform
        comparison.agreeing_case_count.should eq(1)
        comparison.list_of_differences.map(&.case_id).should eq(["b"])
        comparison.list_of_case_ids_in_one_report_only.should eq(["c", "d"])
      end
    end

    it "counts two harness errors on the same case as a difference" do
      with_scratch_directory do |root|
        line = %({"case_id":"a","compiler_label":"x","kind":"run","verdict":"harness_error","reason_for_failure":"IO::Error: boom"}\n)
        left_path = File.join(root, "left.jsonl")
        right_path = File.join(root, "right.jsonl")
        File.write(left_path, line)
        File.write(right_path, line)
        comparison = Conformance::CompareTwoReports.new(left_path, right_path).perform
        comparison.agreeing_case_count.should eq(0)
        comparison.list_of_differences.map(&.case_id).should eq(["a"])
      end
    end
  end
end
