# conformance-case: control_flow/iter/each_break_value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = [1, 2, 3].each { |x| break x if x == 2 }
p r
