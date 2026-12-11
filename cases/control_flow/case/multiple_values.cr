# conformance-case: control_flow/case/multiple_values
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = case 4
    when 1, 2, 3 then "small"
    when 4, 5    then "mid"
    end
puts r
