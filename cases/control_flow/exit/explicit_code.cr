# conformance-case: control_flow/exit/explicit_code
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 3

puts "a"
exit 3
puts "unreachable"
