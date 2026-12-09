# conformance-case: control_flow/while/value_is_nil
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = while false
    end
p v
puts typeof(v)
