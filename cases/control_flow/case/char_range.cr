# conformance-case: control_flow/case/char_range
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = case 'm'
    when 'a'..'f' then "early"
    when 'g'..'z' then "late"
    end
puts r
