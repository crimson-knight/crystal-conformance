# conformance-case: control_flow/case/tuple_underscore
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

case {2, 3}
when {_, 3} then puts "any,3"
end
