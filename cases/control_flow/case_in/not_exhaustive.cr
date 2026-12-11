# conformance-case: control_flow/case_in/not_exhaustive
# kind: compile_error
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# error-line: 11
# error-phase: semantic-main
# upstream-error: case is not exhaustive

x = 1.as(Int32 | String)
case x
in Int32 then puts 1
end
