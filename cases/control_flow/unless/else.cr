# conformance-case: control_flow/unless/else
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

unless 1 > 0
  puts "a"
else
  puts "b"
end
