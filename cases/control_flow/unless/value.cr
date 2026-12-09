# conformance-case: control_flow/unless/value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = unless true
      1
    else
      2
    end
puts v
