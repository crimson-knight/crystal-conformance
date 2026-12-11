# conformance-case: control_flow/case/tuple_literal
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

case {1, "a"}
when {1, String} then puts "match"
end
