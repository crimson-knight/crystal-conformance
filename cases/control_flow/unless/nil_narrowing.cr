# conformance-case: control_flow/unless/nil_narrowing
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 5.as(Int32?)
unless x.nil?
  puts x + 1
end
