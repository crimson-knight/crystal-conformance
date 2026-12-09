# conformance-case: control_flow/if/not_narrowing_else
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 1.as(Int32?)
if !x
  puts "nil"
else
  puts x + 1
end
