# conformance-case: control_flow/loop/break_value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = loop do
  break 42
end
puts v
