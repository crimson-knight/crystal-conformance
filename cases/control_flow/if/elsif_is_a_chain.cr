# conformance-case: control_flow/if/elsif_is_a_chain
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = "s".as(Int32 | String | Nil)
if x.is_a?(Int32)
  puts x + 1
elsif x.is_a?(String)
  puts x.upcase
else
  puts "nil"
end
