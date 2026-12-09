# conformance-case: control_flow/iter/each_with_index_next
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

["a", "b", "c"].each_with_index do |s, i|
  next if i == 1
  puts "#{i}:#{s}"
end
