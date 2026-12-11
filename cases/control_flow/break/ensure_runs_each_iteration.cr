# conformance-case: control_flow/break/ensure_runs_each_iteration
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

i = 0
while true
  begin
    i += 1
    break if i == 2
  ensure
    puts "e#{i}"
  end
end
