# conformance-case: control_flow/case/assign_subject
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

case x = 3
when 3 then puts x * 2
end
