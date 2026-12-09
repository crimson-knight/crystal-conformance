# conformance-case: control_flow/return/type_mismatch
# kind: compile_error
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# error-line: 10
# error-phase: semantic-main
# upstream-error: method ::f must return Int32 but it is returning String

def f : Int32
  "s"
end

f
