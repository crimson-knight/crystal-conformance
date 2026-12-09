# conformance-case: control_flow/return/next_in_captured_block
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

def mk(&b : Int32 -> Int32)
  b
end

pr = mk { |x| next x + 1 if x > 0; -1 }
puts pr.call(1), pr.call(0)
