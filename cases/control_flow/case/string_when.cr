# conformance-case: control_flow/case/string_when
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

case "b"
when "a" then puts 1
when "b" then puts 2
end
