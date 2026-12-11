# conformance-case: control_flow/if/nil_predicate
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = nil.as(Int32?)
if x.nil?
  puts "nil"
end
