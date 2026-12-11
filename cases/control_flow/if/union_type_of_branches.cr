# conformance-case: control_flow/if/union_type_of_branches
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = ARGV.empty? ? 1 : "a"
puts typeof(v)
