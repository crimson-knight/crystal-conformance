# conformance-case: control_flow/while/break_value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = while true
      break 7
    end
p v
