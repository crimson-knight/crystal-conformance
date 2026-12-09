# conformance-case: control_flow/while/compound_condition
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
while (i += 1) < 3
  print i
end
puts
