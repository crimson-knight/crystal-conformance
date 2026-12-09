# conformance-case: control_flow/case_in/enum_members
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

enum E
  A
  B
end

e = E::B
r = case e
    in E::A then 1
    in E::B then 2
    end
puts r
