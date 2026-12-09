# conformance-case: control_flow/until/basic
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
until i >= 3
  i += 1
end
puts i
