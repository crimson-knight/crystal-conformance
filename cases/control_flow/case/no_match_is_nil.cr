# conformance-case: control_flow/case/no_match_is_nil
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = case 9
    when 1 then "x"
    end
p r
