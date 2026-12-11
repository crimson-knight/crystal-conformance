# conformance-case: control_flow/case/regex_when
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

case "hello123"
when /\d+/
  puts "has digits"
  puts $~[0]
end
