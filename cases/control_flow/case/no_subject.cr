# conformance-case: control_flow/case/no_subject
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 5
case
when x < 3  then puts "a"
when x < 10 then puts "b"
end
