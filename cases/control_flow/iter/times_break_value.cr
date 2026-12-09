# conformance-case: control_flow/iter/times_break_value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = 10.times { |i| break i * 2 if i == 3 }
p r
