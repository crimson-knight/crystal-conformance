# conformance-case: control_flow/loop/break
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
loop do
  i += 1
  break if i == 3
end
puts i
