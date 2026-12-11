# conformance-case: control_flow/next/ensure_in_block
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

[1, 2].each do |x|
  begin
    next if x == 1
    puts "body#{x}"
  ensure
    puts "ensure#{x}"
  end
end
