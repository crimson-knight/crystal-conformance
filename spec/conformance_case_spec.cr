require "./spec_helper"

private RUN_HEADER = <<-HEADER
  # conformance-case: control_flow/sample/one
  # kind: run
  # source: hand
  # area: control_flow
  # confirmed: 1.22.2, 1.21.1
  # exit: 3
  HEADER

private ERROR_HEADER = <<-HEADER
  # conformance-case: control_flow/sample/rejected
  # kind: compile_error
  # source: upstream-spec
  # area: control_flow
  # origin: spec/compiler/codegen/while_spec.cr:12 @1.22.2
  # confirmed: 1.22.3
  # error-line: 10
  # error-phase: semantic-main
  # upstream-error: invalid break
  HEADER

describe Conformance::ConformanceCase do
  describe ".from_file" do
    it "reads the header and the expected stdout beside the program" do
      with_scratch_directory do |root|
        path = write_case(root, "control_flow/sample/one.cr", RUN_HEADER, {".stdout" => "1\n"})
        parsed = Conformance::ConformanceCase.from_file(path)
        parsed.case_id.should eq("control_flow/sample/one")
        parsed.kind.run?.should be_true
        parsed.source.hand?.should be_true
        parsed.area.control_flow?.should be_true
        parsed.upstream_expectation.expected_exit_code.should eq(3)
        parsed.upstream_expectation.expected_stdout.should eq("1\n")
        parsed.list_of_confirmed_releases.should eq(["1.22.2", "1.21.1"])
        parsed.diverges_on_alpha?.should be_false
        parsed.expectation_for(Conformance::ExpectationSet::Alpha).should eq(parsed.upstream_expectation)
      end
    end

    it "reads the line and phase a compile error must have, and its provenance" do
      with_scratch_directory do |root|
        path = write_case(root, "control_flow/sample/rejected.cr", ERROR_HEADER)
        parsed = Conformance::ConformanceCase.from_file(path)
        parsed.source.upstream_spec?.should be_true
        parsed.origin.should eq("spec/compiler/codegen/while_spec.cr:12 @1.22.2")
        parsed.upstream_expectation.error_line.should eq(10)
        parsed.upstream_expectation.error_phase.should eq("semantic-main")
      end
    end

    it "uses the alpha overrides of a case that records a divergence" do
      with_scratch_directory do |root|
        header = RUN_HEADER + "\n# alpha-diverges: 2026-12-09-sample\n# alpha-exit: 0"
        path = write_case(root, "control_flow/sample/one.cr", header,
          {".stdout" => "upstream\n", ".alpha.stdout" => "alpha\n"})
        parsed = Conformance::ConformanceCase.from_file(path)
        parsed.diverges_on_alpha?.should be_true
        parsed.alpha_divergence_decision.should eq("2026-12-09-sample")
        alpha = parsed.expectation_for(Conformance::ExpectationSet::Alpha)
        alpha.expected_stdout.should eq("alpha\n")
        alpha.expected_exit_code.should eq(0)
        upstream = parsed.expectation_for(Conformance::ExpectationSet::Upstream)
        upstream.expected_stdout.should eq("upstream\n")
        upstream.expected_exit_code.should eq(3)
      end
    end

    it "raises when an alpha expectation has no alpha-diverges decision" do
      with_scratch_directory do |root|
        path = write_case(root, "control_flow/sample/one.cr", RUN_HEADER, {".alpha.stdout" => "alpha\n"})
        expect_raises(Conformance::Error, /alpha-diverges/) { Conformance::ConformanceCase.from_file(path) }
      end
    end

    it "raises when alpha-diverges names a decision but nothing differs" do
      with_scratch_directory do |root|
        path = write_case(root, "control_flow/sample/one.cr", RUN_HEADER + "\n# alpha-diverges: 2026-12-09-sample")
        expect_raises(Conformance::Error, /no alpha expectation differs/) { Conformance::ConformanceCase.from_file(path) }
      end
    end

    it "raises on a compile_error case without an error line" do
      with_scratch_directory do |root|
        header = ERROR_HEADER.gsub("# error-line: 10\n", "")
        path = write_case(root, "control_flow/sample/rejected.cr", header)
        expect_raises(Conformance::Error, /error-line and error-phase/) { Conformance::ConformanceCase.from_file(path) }
      end
    end

    describe "the exit header" do
      context "at the boundary" do
        it "accepts 0 and 255, the smallest and largest process exit codes" do
          {"0" => 0, "255" => 255}.each do |text, exit_code|
            with_scratch_directory do |root|
              path = write_case(root, "control_flow/sample/one.cr", RUN_HEADER.sub("# exit: 3", "# exit: #{text}"))
              Conformance::ConformanceCase.from_file(path).upstream_expectation.expected_exit_code.should eq(exit_code)
            end
          end
        end
      end

      context "just past the boundary" do
        it "refuses -1 and 256, which no process can exit with" do
          {"-1", "256"}.each do |text|
            with_scratch_directory do |root|
              path = write_case(root, "control_flow/sample/one.cr", RUN_HEADER.sub("# exit: 3", "# exit: #{text}"))
              expect_raises(Conformance::Error, "exit must be from 0 to 255, not #{text}") do
                Conformance::ConformanceCase.from_file(path)
              end
            end
          end
        end

        it "refuses text that is not a whole number or overflows Int32" do
          {"three", "2147483648", "-2147483649", ""}.each do |text|
            with_scratch_directory do |root|
              path = write_case(root, "control_flow/sample/one.cr", RUN_HEADER.sub("# exit: 3", "# exit: #{text}"))
              expect_raises(Conformance::Error, "#{path}: exit is not a whole number: #{text.inspect}") do
                Conformance::ConformanceCase.from_file(path)
              end
            end
          end
        end

        it "refuses an alpha-exit of -1 or 256, and text that is not a whole number" do
          {"-1" => "alpha-exit must be from 0 to 255, not -1", "256" => "alpha-exit must be from 0 to 255, not 256",
           "2147483648" => %(alpha-exit is not a whole number: "2147483648")}.each do |text, message|
            with_scratch_directory do |root|
              header = RUN_HEADER + "\n# alpha-diverges: decisions/sample.md\n# alpha-exit: #{text}"
              path = write_case(root, "control_flow/sample/one.cr", header)
              expect_raises(Conformance::Error, "#{path}: #{message}") { Conformance::ConformanceCase.from_file(path) }
            end
          end
        end
      end

      context "at the boundary of alpha-exit" do
        it "accepts an alpha-exit of 0 and 255" do
          {"0" => 0, "255" => 255}.each do |text, exit_code|
            with_scratch_directory do |root|
              header = RUN_HEADER + "\n# alpha-diverges: decisions/sample.md\n# alpha-exit: #{text}"
              path = write_case(root, "control_flow/sample/one.cr", header)
              Conformance::ConformanceCase.from_file(path).alpha_expectation.expected_exit_code.should eq(exit_code)
            end
          end
        end
      end
    end

    describe "the error-line header" do
      context "at the boundary" do
        it "accepts line 1, the first line of the case file, and Int32::MAX" do
          {"1" => 1, "2147483647" => Int32::MAX}.each do |text, line|
            with_scratch_directory do |root|
              path = write_case(root, "control_flow/sample/rejected.cr", ERROR_HEADER.sub("# error-line: 10", "# error-line: #{text}"))
              Conformance::ConformanceCase.from_file(path).upstream_expectation.error_line.should eq(line)
            end
          end
        end
      end

      context "just past the boundary" do
        it "refuses line 0 and negative lines, which no compiler reports" do
          {"0", "-1"}.each do |text|
            with_scratch_directory do |root|
              path = write_case(root, "control_flow/sample/rejected.cr", ERROR_HEADER.sub("# error-line: 10", "# error-line: #{text}"))
              expect_raises(Conformance::Error, "error-line must be from 1 to #{Int32::MAX}, not #{text}") do
                Conformance::ConformanceCase.from_file(path)
              end
            end
          end
        end

        it "refuses text that is not a whole number or overflows Int32" do
          {"ten", "2147483648"}.each do |text|
            with_scratch_directory do |root|
              path = write_case(root, "control_flow/sample/rejected.cr", ERROR_HEADER.sub("# error-line: 10", "# error-line: #{text}"))
              expect_raises(Conformance::Error, "#{path}: error-line is not a whole number: #{text.inspect}") do
                Conformance::ConformanceCase.from_file(path)
              end
            end
          end
        end
      end
    end

    describe "the alpha-error-line header" do
      context "at the boundary" do
        it "accepts line 1 and Int32::MAX" do
          {"1" => 1, "2147483647" => Int32::MAX}.each do |text, line|
            with_scratch_directory do |root|
              header = ERROR_HEADER + "\n# alpha-diverges: decisions/sample.md\n# alpha-error-line: #{text}"
              path = write_case(root, "control_flow/sample/rejected.cr", header)
              Conformance::ConformanceCase.from_file(path).alpha_expectation.error_line.should eq(line)
            end
          end
        end
      end

      context "just past the boundary" do
        it "refuses line 0, a negative line, and text that is not a whole number" do
          {"0"          => "alpha-error-line must be from 1 to #{Int32::MAX}, not 0",
           "-1"         => "alpha-error-line must be from 1 to #{Int32::MAX}, not -1",
           "2147483648" => %(alpha-error-line is not a whole number: "2147483648")}.each do |text, message|
            with_scratch_directory do |root|
              header = ERROR_HEADER + "\n# alpha-diverges: decisions/sample.md\n# alpha-error-line: #{text}"
              path = write_case(root, "control_flow/sample/rejected.cr", header)
              expect_raises(Conformance::Error, "#{path}: #{message}") { Conformance::ConformanceCase.from_file(path) }
            end
          end
        end
      end
    end

    it "raises on an unknown kind, source, area, or header key" do
      with_scratch_directory do |root|
        {
          {"# kind: run", "# kind: telepathy", /unknown kind/},
          {"# source: hand", "# source: dream", /unknown source/},
          {"# area: control_flow", "# area: astrology", /unknown area/},
          {"# exit: 3", "# exti: 3", /unknown header key "exti"/},
          {"# confirmed: 1.22.2, 1.21.1", "# confirmed: ", /header lacks confirmed/},
        }.each do |(original, replacement, message)|
          path = write_case(root, "control_flow/sample/one.cr", RUN_HEADER.sub(original, replacement))
          expect_raises(Conformance::Error, message) { Conformance::ConformanceCase.from_file(path) }
        end
      end
    end

    it "raises when the case id sits outside its area" do
      with_scratch_directory do |root|
        path = write_case(root, "control_flow/sample/one.cr", RUN_HEADER.sub("# area: control_flow", "# area: literals"))
        expect_raises(Conformance::Error, /does not sit under its area literals/) { Conformance::ConformanceCase.from_file(path) }
      end
    end
  end

  describe ".list_under" do
    it "raises when a case id does not match the case's path" do
      with_scratch_directory do |root|
        write_case(root, "control_flow/elsewhere/one.cr", RUN_HEADER)
        expect_raises(Conformance::Error, /its path says control_flow\/elsewhere\/one/) do
          Conformance::ConformanceCase.list_under(root)
        end
      end
    end

    it "reads every case in this repository, sorted by case id" do
      list_of_cases = Conformance::ConformanceCase.list_under(CASE_ROOT)
      list_of_cases.size.should be >= 95
      list_of_cases.map(&.case_id).should eq(list_of_cases.map(&.case_id).sort)
    end
  end
end

describe Conformance::LanguageArea do
  describe ".from_folder_name?" do
    it "maps every area's folder name back to the area" do
      Conformance::LanguageArea.values.size.should eq(13)
      Conformance::LanguageArea.values.each do |area|
        Conformance::LanguageArea.from_folder_name?(area.folder_name).should eq(area)
      end
      Conformance::LanguageArea::LibFunC.folder_name.should eq("lib_fun_c")
    end

    it "has a folder under cases/ for every area" do
      Conformance::LanguageArea.values.each do |area|
        Dir.exists?(File.join(CASE_ROOT, area.folder_name)).should be_true
      end
    end
  end
end
