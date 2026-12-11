# conformance-case: control_flow/unless/suffix
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

puts "x" unless false
puts "y" unless true
