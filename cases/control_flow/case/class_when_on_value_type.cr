# conformance-case: control_flow/case/class_when_on_value_type
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

def kind(v)
  case v
  when Nil    then "nil"
  when Bool   then "bool"
  when Number then "number"
  else             "other"
  end
end

puts kind(nil), kind(true), kind(2.5), kind("s")
