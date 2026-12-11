# conformance-case: control_flow/while/break
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
while true
  i += 1
  break if i == 4
end
puts i
