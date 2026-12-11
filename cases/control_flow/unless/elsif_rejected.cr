# conformance-case: control_flow/unless/elsif_rejected
# kind: compile_error
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# error-line: 12
# error-phase: parse
# upstream-error: expecting identifier 'end', not 'elsif'

unless true
  1
elsif false
  2
end
