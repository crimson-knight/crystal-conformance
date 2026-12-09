# conformance-case: control_flow/case/implicit_method_call
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

r = case 4
    when .odd?  then "odd"
    when .even? then "even"
    end
puts r
