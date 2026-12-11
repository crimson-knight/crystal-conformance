# conformance-case: control_flow/return/early
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

def f(x)
  return "neg" if x < 0
  "nonneg"
end

puts f(-1), f(1)
