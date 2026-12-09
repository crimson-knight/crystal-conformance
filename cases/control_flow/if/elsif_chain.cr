# conformance-case: control_flow/if/elsif_chain
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

[1, 5, 10].each do |n|
  label = if n < 3
            "low"
          elsif n < 7
            "mid"
          else
            "high"
          end
  puts label
end
