# Exits around and after the reuse. Each scenario prints what the callee saw; compare with the interpreter.
N = 60
K = :k0
def ident(x) = x
$log = []
def scenario(name)
  $log = []
  yield
  puts "#{name}: #{$log.uniq.size == $log.size ? '' : ''}#{$log.inspect.sub(/\A(.{0,3000}).*\z/m, '\1')}"
end
def redefine_k(v) = (Object.send(:remove_const, :K); Object.const_set(:K, v); v)

# 1. Invalidate a constant the (inlined) callee reads, from an argument expression.
def c1(s, *a) = [s, K, a]
def call1(x, hit) = c1(*x, hit ? redefine_k(:new) : 4)
scenario(:const_lead) { N.times { |i| $log << call1([1, 2, 3], i == N - 5) } }
Object.send(:remove_const, :K); K = :k0
def c1e(*a) = [K, a]
def call1e(x, hit) = c1e(*x, hit ? redefine_k(:new) : 4)
scenario(:const_exact) { N.times { |i| $log << call1e([1, 2, 3], i == N - 5) } }
Object.send(:remove_const, :K); K = :k0
def c1o(s, t = :dt, *a, k: :dk) = [s, t, K, a, k]
def call1o(x, hit) = c1o(*x, hit ? redefine_k(:new) : 4, k: 7)
scenario(:const_opt_kw) { N.times { |i| $log << call1o([1, 2, 3], i == N - 5) } }
Object.send(:remove_const, :K); K = :k0
def c1p(s, *a, z) = [s, K, a, z]
def call1p(x, hit) = c1p(*x, hit ? redefine_k(:new) : 4)
scenario(:const_post) { N.times { |i| $log << call1p([1, 2, 3], i == N - 5) } }
Object.send(:remove_const, :K); K = :k0
def c1h(s, *a, h) = [s, K, a, h]
def call1h(x, hit) = c1h(*x, hit ? redefine_k(:new) : 4, k: ident(1))
scenario(:const_kwhash_post) { N.times { |i| $log << call1h([1, 2, 3], i == N - 5) } }

# 2. Redefine a basic operation and a method the callee calls, from an argument expression.
class I2 < Struct.new(:v); def plus(o) = v + o; end
def helper2(a) = a.size
def c2(s, *a) = [s, helper2(a), a]
def call2(x, hit) = c2(*x, hit ? (Object.class_eval('def helper2(a) = -a.size'); 4) : 4)
scenario(:method_redef) { N.times { |i| $log << call2([1, 2, 3], i == N - 5) } }

# 3. Redefine the callee itself from an argument expression.
def c3(s, *a) = [s, a]
def call3(x, hit) = c3(*x, hit ? (Object.class_eval('def c3(*a) = [:re, a]'); 4) : 4)
scenario(:callee_redef) { N.times { |i| $log << call3([1, 2, 3], i == N - 5) } }

# 4. Nested inlining: both levels reuse an array.
Object.send(:remove_const, :K); K = :k0
def c4b(s, *a) = [s, K, a]
def c4a(s, *a) = [s, a, c4b(*a, s)]
def call4(x, hit) = c4a(*x, hit ? redefine_k(:new) : 4)
scenario(:nested) { N.times { |i| $log << call4([1, 2, 3], i == N - 5) } }

# 5. Exits inside the callee after the array was taken: type guard, overflow, exception, throw, TracePoint.
def c5(s, *a) = [s + 1, a, a.size]
def call5(x, y) = c5(*x, y)
scenario(:fixnum_exit) { N.times { |i| $log << call5([i == N - 5 ? 1.5 : 1, 2, 3], 4) }; $log << call5([2**62 - 1, 2], 3); $log << (call5(['s'], 3) rescue $!.class) }
def c6(s, *a) = (raise ArgumentError, a.inspect if s == :boom; [s, a])
def call6(x, y) = begin; c6(*x, y); rescue ArgumentError => e; [e.message, x]; end
scenario(:raise) { N.times { |i| $log << call6([i % 7 == 6 ? :boom : 1, 2, 3], 4) } }
def call6r(x, y) = (n = 0; begin; c6(*(n == 0 ? x : [1, *x.drop(1)]), y); rescue ArgumentError => e; n += 1; $log << e.message; retry; end)
scenario(:retry) { N.times { |i| $log << call6r([i % 7 == 6 ? :boom : 1, 2, 3], 4) } }
def c7(s, *a) = [s, (s == :tp ? (TracePoint.new(:line) {}.enable {}; a << 1; a) : a)]
def call7(x, y) = c7(*x, y)
scenario(:tracepoint) { N.times { |i| $log << call7([i == N - 5 ? :tp : 1, 2, 3], 4) } }
def c7b(s, *a) = [s, binding.local_variables.map { |l| binding.local_variable_get(l) }, a]
def call7b(x, y) = c7b(*x, y)
scenario(:binding) { N.times { $log << call7b([1, 2, 3], 4) } }
def call7t(x, hit) = c3(*x, hit ? ($tp = TracePoint.new(:call) { |t| $log << [t.method_id, t.parameters] }; $tp.enable; 4) : 4)
scenario(:tracepoint_arg) { N.times { |i| $log << call7t([1, 2, 3], i == N - 5); $tp&.disable } }

# 6. Length mismatch, polymorphic lengths and receivers, ruby2_keywords hash, singleton receiver.
class P1; def m(s, *a) = [1, s, a]; end
class P2; def m(*a) = [2, a]; end
class P3; def m(s, t = 5, *a, k: 0) = [3, s, t, a, k]; end
class P4; def m(s, *a, z) = [4, s, a, z]; end
def call8(o, x, y) = o.m(*x, y)
scenario(:poly) { (N * 4).times { |i| $log << call8([P1, P2, P3, P4][i % 4].new, (1..(i % 5) + 1).to_a, :y) } }
scenario(:rk) { N.times { |i| $log << call8(P1.new, [1, 2], i == N - 5 ? Hash.ruby2_keywords_hash({ k: 1 }) : 4) } }
ruby2_keywords def d9(*a) = P3.new.m(*a)
def call9(*a, **k) = d9(*a, 1, **k)
scenario(:delegate) { N.times { |i| $log << call9(1, 2, k: i) } }
def call10(o, x, &b) = o.m(*x, 4, &b)
scenario(:blockarg) { N.times { |i| $log << call10(P1.new, [1, 2], &(i.odd? ? nil : :b.to_proc)) } }

# 7. super and define_method.
class S1; def m(s, *a) = [s, a]; end
class S2 < S1; def m(*a) = super(*a, 9); define_method(:dm) { |s, *a| [s, a] }; def call(x) = dm(*x, 1); end
scenario(:super) { N.times { $log << S2.new.m(1, 2) << S2.new.call([1, 2]) } }

# 8. The callee keeps its array; later calls and the caller must not see it change.
$keep = []
def c11(s, *a) = $keep << a
def call11(x, y) = c11(*x, y)
scenario(:retained) { x = [1, 2, 3]; N.times { |i| call11(x, i) }; $keep.each_slice(2) { |p, q| p << :p; q.clear }; $log << $keep << x }

# 9. Continuation-like re-entry: an argument expression that runs the same call site again.
def call12(x, n) = c3b(*x, n > 0 ? call12([n, *x], n - 1) : 0)
def c3b(s, *a) = [s, a]
scenario(:reenter) { N.times { $log << call12([1, 2], 3) } }

# 10. Long arrays take rb_ary_behead's sharing path.
def call13(x, y) = c3b(*x, y)
scenario(:long) { [14, 15, 16, 17, 64, 200].each { |l| 40.times { |i| GC.start if i % 10 == 9; r = call13((1..l).to_a, :e); $log << [r[0], r[1].size, r[1].first, r[1].last, r[1].frozen?] } } }
