module Conformance
  # Kinds of expected result a case can declare.
  enum CaseKind
    # Compiles, runs, and compares stdout and exit code.
    Run
    # Fails to compile at a given line, in a given compiler phase.
    CompileError
  end

  # Which expectations a compiler is judged by. Upstream releases use the
  # case's own expectations; crystal-alpha uses the `alpha-` overrides of a
  # case that records a deliberate divergence, and the case's own otherwise.
  enum ExpectationSet
    Upstream
    Alpha
  end

  # What one compiler must do with one case.
  #
  # A compile error matches when compilation fails at the same line in the
  # same compiler phase (the kind of reason); the message text may differ.
  record CaseExpectation,
    expected_stdout : String = "",
    expected_exit_code : Int32 = 0,
    stderr_contains : String? = nil,
    error_line : Int32? = nil,
    error_phase : String? = nil
end
