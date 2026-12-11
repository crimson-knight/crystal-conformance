# conformance-case: control_flow/exit/top_level_return
# kind: compile_error
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# error-line: 11
# error-phase: semantic-main
# upstream-error: can't return from top level

puts "before"
return if ARGV.empty?
puts "after"
