# conformance-case: control_flow/exit/noreturn_method
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 4

def stop : NoReturn
  exit 4
end

stop if true
puts "unreachable"
