# conformance-case: control_flow/iter/map_next_value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = [1, 2, 3].map { |x| next 0 if x == 2; x * 10 }
p r
