# conformance-case: control_flow/return/bare_is_nil
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

def f
  return
end

p f
