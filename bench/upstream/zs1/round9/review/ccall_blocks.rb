# C calls (fixed-arity -> CCallWithFrame, variadic -> CCallVariadic) with an
# iseq block, a Symbol block arg, and no block, run hot under ZJIT.
def fixed_iseq(a) = a.map { |x| x + 1 }          # Array#map (argc 0)
def fixed_sym(a) = a.map(&:succ)
def fixed_none(a) = a.map.to_a
def var_iseq(a) = a.each_slice(2) { |s| s }       # Enumerable#each_slice (argc 1) returns recv
def var_sym(a) = a.sum(0, &:succ)                 # Array#sum (argc -1)
def var_iseq2(a) = a.sum(0) { |x| x * 2 }
def var_none(a) = a.sum(0)
def nested(a) = a.map { |x| [x].map(&:to_s) }
r = nil
30.times do
  a = [1, 2, 3]
  r = [fixed_iseq(a), fixed_sym(a), fixed_none(a), var_iseq(a), var_sym(a), var_iseq2(a), var_none(a), nested(a)]
end
p r
p RubyVM::ZJIT.enabled? if defined?(RubyVM::ZJIT)
