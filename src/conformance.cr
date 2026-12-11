require "json"
require "./conformance/language_area"
require "./conformance/case_expectation"
require "./conformance/conformance_case"
require "./conformance/case_shard"
require "./conformance/case_outcome"
require "./conformance/run_process_with_deadline"
require "./conformance/compiler_failure"
require "./conformance/run_case_against_compiler"
require "./conformance/run_suite_against_compiler"
require "./conformance/compare_two_reports"
require "./conformance/command_line"

# Runs language conformance cases (one small program plus its expected result)
# against any Crystal compiler binary and compares the results of two compilers.
module Conformance
  VERSION = "0.2.0"

  # Raised when a case file, a report, or a command line option cannot be read
  # as this suite expects.
  class Error < Exception
  end

  Log = ::Log.for(self)
end
