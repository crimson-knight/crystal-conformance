module Conformance
  # One case on which two compilers behaved differently.
  record BehaviorDifference, case_id : String, left : CaseOutcome, right : CaseOutcome

  # Compares two reports case by case on observed behavior, independent of
  # what each case expects.
  struct CompareTwoReports
    getter list_of_differences = [] of BehaviorDifference
    getter list_of_case_ids_in_one_report_only = [] of String
    getter agreeing_case_count = 0

    def initialize(@left_report_path : String, @right_report_path : String)
    end

    # Reads both reports, sorts every case into agreeing, differing, or in one
    # report only, and returns itself.
    def perform : self
      left_outcomes = read(@left_report_path)
      right_outcomes = read(@right_report_path)
      (left_outcomes.keys | right_outcomes.keys).sort.each do |case_id|
        left = left_outcomes[case_id]?
        right = right_outcomes[case_id]?
        if left && right
          # A harness error observed nothing, so it never counts as agreement.
          if !left.harness_error? && !right.harness_error? && left.observed_signature == right.observed_signature
            @agreeing_case_count += 1
          else
            @list_of_differences << BehaviorDifference.new(case_id, left, right)
          end
        else
          @list_of_case_ids_in_one_report_only << case_id
        end
      end
      self
    end

    # Reads one report, raising `Conformance::Error` when a case id appears twice.
    private def read(report_path : String) : Hash(String, CaseOutcome)
      outcomes_by_case_id = {} of String => CaseOutcome
      File.read_lines(report_path).reject(&.blank?).each do |line|
        outcome = CaseOutcome.from_json(line)
        if outcomes_by_case_id.has_key?(outcome.case_id)
          raise Error.new("#{report_path}: case #{outcome.case_id} appears more than once")
        end
        outcomes_by_case_id[outcome.case_id] = outcome
      end
      outcomes_by_case_id
    end
  end
end
