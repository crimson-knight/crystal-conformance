# conformance-case: control_flow/if/assign_in_condition
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

h = {"a" => 1}
if v = h["a"]?
  puts v * 10
end
if w = h["b"]?
  puts w
else
  puts "none"
end
