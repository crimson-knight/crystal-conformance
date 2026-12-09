# conformance-case: control_flow/if/begin_block_value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = begin
  1
  2
end
puts v
