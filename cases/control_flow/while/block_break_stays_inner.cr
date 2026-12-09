# conformance-case: control_flow/while/block_break_stays_inner
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

n = 0
while n < 1
  [1, 2].each { break }
  puts "after each"
  n += 1
end
