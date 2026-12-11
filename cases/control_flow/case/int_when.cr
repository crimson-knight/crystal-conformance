# conformance-case: control_flow/case/int_when
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

case 2
when 1 then puts "one"
when 2 then puts "two"
else        puts "other"
end
