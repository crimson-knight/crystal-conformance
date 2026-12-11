# conformance-case: control_flow/case_in/enum_predicates
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

enum E
  A
  B
end

e = E::A
r = case e
    in .a? then "a"
    in .b? then "b"
    end
puts r
