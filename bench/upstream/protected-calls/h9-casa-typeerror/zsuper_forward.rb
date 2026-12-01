class Q; def m(...) = n(...); def n(a, k: nil) = [a, k]; end
class P < Q; def m(a, k: nil) = super; end
o = P.new
5.times { |i| r = o.m(:a, k: :k); raise "#{i} #{r.inspect}" unless r == [:a, :k] }
puts "ok"
