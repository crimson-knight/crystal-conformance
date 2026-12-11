# conformance-case: control_flow/if/else
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 3
if x > 5
  puts "big"
else
  puts "small"
end
