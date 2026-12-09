# conformance-case: control_flow/case/when_uses_triple_equals
# kind: run
# source: hand
# area: control_flow
# confirmed: 1.22.2, 1.22.3
# exit: 0

struct Even
  def ===(other : Int32)
    other.even?
  end
end

case 6
when Even.new then puts "even via ==="
end
