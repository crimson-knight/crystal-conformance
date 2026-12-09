# conformance-case: control_flow/while/assign_in_condition
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

a = [1, 2, 3]
while v = a.shift?
  puts v
end
