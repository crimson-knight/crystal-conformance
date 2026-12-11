# conformance-case: control_flow/if/and_narrows_both
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

a = "x".as(String?)
b = 2.as(Int32?)
if a && b
  puts a * b
end
