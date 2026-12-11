# conformance-case: control_flow/if/responds_to_narrowing
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = "hi".as(Int32 | String)
if x.responds_to?(:upcase)
  puts x.upcase
end
