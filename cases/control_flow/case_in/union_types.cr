# conformance-case: control_flow/case_in/union_types
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 1.as(Int32 | String)
case x
in Int32  then puts "i"
in String then puts "s"
end
