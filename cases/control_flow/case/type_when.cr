# conformance-case: control_flow/case/type_when
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = "s".as(Int32 | String)
case x
when Int32  then puts "int #{x + 1}"
when String then puts "str #{x.size}"
end
