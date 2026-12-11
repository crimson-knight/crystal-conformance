# conformance-case: control_flow/while/count
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
while i < 3
  puts i
  i += 1
end
