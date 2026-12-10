require "./spec_helper"

# Runs the command line with *arguments* and returns the exit code, stdout and stderr.
private def run_command_line(arguments : Array(String)) : {Int32, String, String}
  output = IO::Memory.new
  error_output = IO::Memory.new
  exit_code = Conformance::CommandLine.main(arguments, output, error_output)
  {exit_code, output.to_s, error_output.to_s}
end

private def run_options(extra : Array(String)) : Conformance::RunOptions
  Conformance::CommandLine.parse_run_options(["--compiler", "crystal", "--label", "spec"] + extra)
end

private def write_report(path : String, list_of_lines : Array(Conformance::CaseOutcome)) : String
  File.write(path, list_of_lines.map(&.to_json).join("\n") + "\n")
  path
end

private def outcome_line(case_id : String, stdout : String) : Conformance::CaseOutcome
  Conformance::CaseOutcome.new(case_id: case_id, compiler_label: "spec", kind: "run", verdict: "pass",
    program_exit_code: 0, observed_stdout: stdout)
end

describe Conformance::CommandLine do
  describe ".parse_run_options" do
    it "reads every option" do
      options = run_options(["--cases", "c", "--work", "w", "--jobs", "3", "--shard", "2/4",
                             "--expectations", "alpha", "--report", "r.jsonl", "--fresh-cache-per-case"])
      options.case_root.should eq("c")
      options.work_directory.should eq("w")
      options.worker_count.should eq(3)
      options.shard.to_s.should eq("2/4")
      options.expectation_set.should eq(Conformance::ExpectationSet::Alpha)
      options.report_path.should eq("r.jsonl")
      options.fresh_cache_per_case.should be_true
    end

    it "refuses a missing --compiler or --label" do
      expect_raises(Conformance::Error, "--compiler and --label are required") do
        Conformance::CommandLine.parse_run_options(["--label", "spec"])
      end
    end

    it "refuses an unknown option by name" do
      expect_raises(Conformance::Error, "unknown option --nope") { run_options(["--nope"]) }
    end

    describe "--jobs" do
      context "at the boundary" do
        it "accepts 1 and Int32::MAX" do
          run_options(["--jobs", "1"]).worker_count.should eq(1)
          run_options(["--jobs", "2147483647"]).worker_count.should eq(Int32::MAX)
        end
      end

      context "just past the boundary" do
        it "refuses 0 and negative counts" do
          {"0", "-1"}.each do |text|
            expect_raises(Conformance::Error, "--jobs must be at least 1") { run_options(["--jobs", text]) }
          end
        end

        it "refuses text that is not a whole number or overflows Int32" do
          {"x", "2147483648", ""}.each do |text|
            expect_raises(Conformance::Error, "--jobs expects a whole number, not #{text.inspect}") do
              run_options(["--jobs", text])
            end
          end
        end
      end
    end

    describe "--expectations" do
      it "accepts upstream and alpha" do
        run_options(["--expectations", "upstream"]).expectation_set.should eq(Conformance::ExpectationSet::Upstream)
        run_options(["--expectations", "alpha"]).expectation_set.should eq(Conformance::ExpectationSet::Alpha)
      end

      it "refuses any other set by name" do
        expect_raises(Conformance::Error, %(--expectations expects upstream or alpha, not "nope")) do
          run_options(["--expectations", "nope"])
        end
      end
    end
  end

  describe ".main" do
    it "exits 2 and prints the usage without a subcommand" do
      exit_code, _, error_text = run_command_line([] of String)
      exit_code.should eq(2)
      error_text.should contain("usage: conformance run")
    end

    it "exits 2 with the message on a usage error" do
      exit_code, _, error_text = run_command_line(["run", "--compiler", "crystal", "--label", "spec", "--jobs", "0"])
      exit_code.should eq(2)
      error_text.should eq("conformance: --jobs must be at least 1\n")
    end

    it "exits 0 when every case passed and 1 when one missed" do
      with_scratch_directory do |root|
        header = "# conformance-case: control_flow/cli/sample\n# kind: run\n# source: hand\n" \
                 "# area: control_flow\n# confirmed: 1.22.3"
        case_path = write_case(root, "cases/control_flow/cli/sample.cr", header, {".stdout" => "yes\n"}, %(puts "yes"))
        arguments = ["run", "--compiler", SPEC_COMPILER, "--label", "spec", "--cases", File.join(root, "cases"),
                     "--work", File.join(root, "work"), "--report", File.join(root, "report.jsonl"), "--jobs", "1"]

        exit_code, output_text, _ = run_command_line(arguments)
        exit_code.should eq(0)
        output_text.should contain("spec: 1/1 pass, shard=1/1")

        File.write(case_path.rchop(".cr") + ".stdout", "no\n")
        exit_code, output_text, _ = run_command_line(arguments)
        exit_code.should eq(1)
        output_text.should contain("FAIL control_flow/cli/sample: stdout differs")
      end
    end

    describe "compare" do
      it "exits 0 when both reports agree on every case" do
        with_scratch_directory do |root|
          left = write_report(File.join(root, "left.jsonl"), [outcome_line("a/one", "1\n")])
          right = write_report(File.join(root, "right.jsonl"), [outcome_line("a/one", "1\n")])
          exit_code, output_text, _ = run_command_line(["compare", left, right])
          exit_code.should eq(0)
          output_text.should eq("agree=1 differ=0 one-side=0\n")
        end
      end

      it "exits 1 when a case differs" do
        with_scratch_directory do |root|
          left = write_report(File.join(root, "left.jsonl"), [outcome_line("a/one", "1\n")])
          right = write_report(File.join(root, "right.jsonl"), [outcome_line("a/one", "2\n")])
          exit_code, output_text, _ = run_command_line(["compare", left, right])
          exit_code.should eq(1)
          output_text.should contain("DIFF a/one")
        end
      end

      it "exits 1 when a case appears in one report only" do
        with_scratch_directory do |root|
          left = write_report(File.join(root, "left.jsonl"), [outcome_line("a/one", "1\n"), outcome_line("a/two", "2\n")])
          right = write_report(File.join(root, "right.jsonl"), [outcome_line("a/one", "1\n")])
          exit_code, output_text, _ = run_command_line(["compare", left, right])
          exit_code.should eq(1)
          output_text.should contain("ONLY-ONE-SIDE a/two")
        end
      end

      it "exits 2 when a report names a case twice" do
        with_scratch_directory do |root|
          left = write_report(File.join(root, "left.jsonl"), [outcome_line("a/one", "1\n"), outcome_line("a/one", "2\n")])
          right = write_report(File.join(root, "right.jsonl"), [outcome_line("a/one", "1\n")])
          exit_code, _, error_text = run_command_line(["compare", left, right])
          exit_code.should eq(2)
          error_text.should contain("case a/one appears more than once")
        end
      end

      it "exits 2 without exactly two reports" do
        exit_code, _, error_text = run_command_line(["compare", "only.jsonl"])
        exit_code.should eq(2)
        error_text.should contain("usage: conformance compare")
      end
    end
  end
end
