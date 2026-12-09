# conformance-case: control_flow/if/literal_true_condition_typeof
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = if true
      1
    else
      "a"
    end
puts typeof(v)
