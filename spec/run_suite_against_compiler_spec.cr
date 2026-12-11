require "./spec_helper"

private def run_case_header(case_id : String) : String
  "# conformance-case: #{case_id}\n# kind: run\n# source: hand\n# area: control_flow\n# confirmed: 1.22.3"
end

# Writes the cases (id => stdout the case expects) and returns them as read.
private def write_suite(root : String, cases : Hash(String, String)) : Array(Conformance::ConformanceCase)
  cases.each do |case_id, expected_stdout|
    write_case(root, "#{case_id}.cr", run_case_header(case_id), {".stdout" => expected_stdout}, %(puts "yes"))
  end
  Conformance::ConformanceCase.list_under(root)
end

describe Conformance::RunSuiteAgainstCompiler do
  describe "#perform" do
    it "judges every case, returns the outcomes sorted by case id, and writes one report line each" do
      with_scratch_directory do |root|
        list_of_cases = write_suite(root, {
          "control_flow/suite/c_passes"  => "yes\n",
          "control_flow/suite/a_passes"  => "yes\n",
          "control_flow/suite/b_differs" => "no\n",
        })
        report_path = File.join(root, "reports", "report.jsonl")
        list_of_outcomes = Conformance::RunSuiteAgainstCompiler.new(list_of_cases, SPEC_COMPILER, "spec",
          File.join(root, "work"), 2, report_path).perform

        list_of_outcomes.map(&.case_id).should eq(%w[
          control_flow/suite/a_passes control_flow/suite/b_differs control_flow/suite/c_passes
        ])
        list_of_outcomes.map(&.verdict).should eq(%w[pass fail pass])
        list_of_outcomes[1].reason_for_failure.should eq("stdout differs")
        list_of_report_outcomes = File.read_lines(report_path).map { |line| Conformance::CaseOutcome.from_json(line) }
        list_of_report_outcomes.map(&.case_id).should eq(list_of_outcomes.map(&.case_id))
        list_of_report_outcomes.map(&.verdict).should eq(%w[pass fail pass])
      end
    end

    it "turns an unexpected exception in a worker into a harness_error outcome and still finishes" do
      with_scratch_directory do |root|
        list_of_cases = write_suite(root, {"control_flow/suite/first" => "yes\n"})
        # A NUL byte in the source path (built without File.join, which checks for it)
        # makes copying the case raise ArgumentError,
        # an exception that is neither IO::Error nor File::Error.
        broken = Conformance::ConformanceCase.new(case_id: "control_flow/suite/broken",
          source_path: "#{root}/broken\0case.cr", kind: Conformance::CaseKind::Run,
          source: list_of_cases.first.source, area: list_of_cases.first.area,
          upstream_expectation: Conformance::CaseExpectation.new)
        report_path = File.join(root, "report.jsonl")
        list_of_outcomes = Conformance::RunSuiteAgainstCompiler.new(list_of_cases + [broken], SPEC_COMPILER, "spec",
          File.join(root, "work"), 2, report_path).perform

        list_of_outcomes.map(&.case_id).should eq(%w[control_flow/suite/broken control_flow/suite/first])
        list_of_outcomes[0].harness_error?.should be_true
        list_of_outcomes[0].reason_for_failure.should start_with("ArgumentError: ")
        list_of_outcomes[1].passed?.should be_true
        File.read_lines(report_path).size.should eq(2)
      end
    end

    it "writes an empty report for an empty list of cases" do
      with_scratch_directory do |root|
        report_path = File.join(root, "report.jsonl")
        Conformance::RunSuiteAgainstCompiler.new(Array(Conformance::ConformanceCase).new, SPEC_COMPILER, "spec",
          File.join(root, "work"), 1, report_path).perform.should be_empty
        File.read(report_path).should eq("")
      end
    end
  end
end
