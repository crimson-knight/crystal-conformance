# conformance-case: control_flow/case/symbol_value
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = case 3
    when 3 then :three
    else        :other
    end
puts r
