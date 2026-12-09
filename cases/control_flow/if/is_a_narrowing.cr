# conformance-case: control_flow/if/is_a_narrowing
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 1.as(Int32 | String)
if x.is_a?(Int32)
  puts x + 1
end
