# conformance-case: control_flow/return/ensure_runs
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

def f
  return 1
ensure
  puts "ensure"
end

puts f
