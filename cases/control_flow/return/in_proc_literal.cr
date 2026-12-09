# conformance-case: control_flow/return/in_proc_literal
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

pr = ->(x : Int32) { return x * 2 if x > 0; 0 }
puts pr.call(3), pr.call(-1)
