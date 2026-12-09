# conformance-case: control_flow/if/truthy_narrowing_in_block
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

[1, nil, 3].each do |e|
  if e
    puts e + 1
  else
    puts "nil"
  end
end
