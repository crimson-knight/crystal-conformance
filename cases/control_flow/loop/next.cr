# conformance-case: control_flow/loop/next
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
s = 0
loop do
  i += 1
  break if i > 5
  next if i.odd?
  s += i
end
puts s
