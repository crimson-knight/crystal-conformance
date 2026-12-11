# conformance-case: control_flow/while/nested_break_inner_only
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

pairs = [] of String
i = 0
while i < 3
  j = 0
  while true
    break if j == 2
    pairs << "#{i}#{j}"
    j += 1
  end
  i += 1
end
puts pairs.join(",")
