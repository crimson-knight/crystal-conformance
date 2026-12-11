# conformance-case: control_flow/logic/short_circuit
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

def t(s)
  puts s
  true
end

def f(s)
  puts s
  false
end

f("1") && t("2")
t("3") || t("4")
