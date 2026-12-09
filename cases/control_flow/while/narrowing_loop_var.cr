# conformance-case: control_flow/while/narrowing_loop_var
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 3.as(Int32?)
while x
  puts x
  x = x > 1 ? x - 1 : nil
end
