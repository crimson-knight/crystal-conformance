# conformance-case: control_flow/iter/step
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

1.step(to: 7, by: 3) { |i| print i, " " }
puts
