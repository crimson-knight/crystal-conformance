# conformance-case: control_flow/return/multiple_values_tuple
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

def f
  return 1, 2
end

p f
