# conformance-case: control_flow/if/ternary_narrowing
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 2.as(Int32?)
puts x ? x * 2 : 0
