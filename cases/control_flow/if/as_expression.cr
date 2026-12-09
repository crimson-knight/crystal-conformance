# conformance-case: control_flow/if/as_expression
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = if false
      1
    else
      2
    end
puts v
