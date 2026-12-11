# conformance-case: control_flow/while/next
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
while i < 5
  i += 1
  next if i.even?
  puts i
end
