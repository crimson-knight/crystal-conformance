# conformance-case: control_flow/iter/each_break_nil
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = [1, 2].each { |x| break if x == 1 }
p r
