# conformance-case: control_flow/exit/at_exit_order
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

at_exit { puts "bye" }
puts "hi"
