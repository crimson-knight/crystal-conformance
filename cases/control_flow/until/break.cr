# conformance-case: control_flow/until/break
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 10
until false
  i -= 3
  break if i < 0
end
puts i
