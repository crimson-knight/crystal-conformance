# conformance-case: control_flow/case/range
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = case 15
    when 0..9   then "one digit"
    when 10..99 then "two digits"
    end
puts r
