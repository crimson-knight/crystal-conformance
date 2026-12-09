# conformance-case: control_flow/until/next
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
until i == 4
  i += 1
  next if i == 2
  print i
end
puts
