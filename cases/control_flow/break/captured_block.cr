# conformance-case: control_flow/break/captured_block
# kind: compile_error
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# error-line: 14
# error-phase: semantic-main
# upstream-error: can't break from captured block

def mk(&b : -> Nil)
  b
end

mk { break }
