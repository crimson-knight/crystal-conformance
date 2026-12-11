# conformance-case: control_flow/if/no_else_is_nilable
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

v = if ARGV.size > 100
      1
    end
p v
puts typeof(v)
