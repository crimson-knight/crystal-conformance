# conformance-case: control_flow/case_in/nilable
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

x = nil.as(Int32?)
case x
in Nil   then puts "n"
in Int32 then puts "i"
end
