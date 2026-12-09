# conformance-case: control_flow/logic/and_value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

puts(1 && "two")
p(nil && 1)
