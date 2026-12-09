# conformance-case: control_flow/case_in/bool
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

b = ARGV.empty?
case b
in true  then puts "T"
in false then puts "F"
end
