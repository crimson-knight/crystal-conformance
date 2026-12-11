# conformance-case: control_flow/if/ternary_nested
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 0
puts x > 0 ? "pos" : x < 0 ? "neg" : "zero"
