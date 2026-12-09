# conformance-case: control_flow/case/type_list_when
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = 1.5.as(Int32 | Float64 | String)
case x
when Int32, Float64 then puts "num"
else                     puts "str"
end
