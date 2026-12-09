# conformance-case: control_flow/exit/uncaught_exception
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 1
# stderr-contains: boom

raise "boom"
