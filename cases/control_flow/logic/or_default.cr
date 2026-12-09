# conformance-case: control_flow/logic/or_default
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = nil || 5
puts v
puts(false || "s")
