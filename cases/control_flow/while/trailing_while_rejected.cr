# conformance-case: control_flow/while/trailing_while_rejected
# kind: compile_error
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# error-line: 13
# error-phase: parse
# upstream-error: trailing `while` is not supported

i = 0
begin
  i += 1
end while i < 0
puts i
