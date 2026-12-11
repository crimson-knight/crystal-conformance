# conformance-case: control_flow/return/from_block_returns_method
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

def first_even(a)
  a.each { |x| return x if x.even? }
  nil
end

p first_even([1, 3, 4, 5])
p first_even([1])
