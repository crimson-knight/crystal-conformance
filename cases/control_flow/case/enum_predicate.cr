# conformance-case: control_flow/case/enum_predicate
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

enum Color
  Red
  Green
end

c = Color::Green
case c
when .red?   then puts "r"
when .green? then puts "g"
end
