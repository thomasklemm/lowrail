# Differential probe: prints one line per case; output must match the interpreter.
# usage: ruby [opts] probe.rb
def show(v)
  case v
  when Array then "#{v.class}#{v.frozen? ? '!' : ''}[#{v.map { |e| show(e) }.join(',')}]"
  when Hash then "#{v.class}{#{v.map { |k, e| "#{show k}=>#{show e}" }.join(',')}}#{Hash.ruby2_keywords_hash?(v) ? 'K' : ''}"
  else v.inspect
  end
end
def out(name, v) = puts("#{name}: #{v}")

class Sub < Array; end
class ToA; def initialize(a) = @a = a; def to_a = @a; def inspect = 'ToA'; end

CALLEES = {
  exact: '(*r)', lead1: '(a, *r)', lead2: '(a, b, *r)', opt1: '(a = :da, *r)', opt2: '(a = :da, b = :db, *r)',
  lead_opt: '(a, b = :db, *r)', post1: '(*r, z)', post2: '(*r, y, z)', lead_post: '(a, *r, z)',
  lead_opt_post: '(a, b = :db, *r, z)', kw: '(a, *r, k: :dk)', kwreq: '(a, *r, k:)', kwcalc: '(a, *r, k: [a].size)',
  opt_kw: '(a, b = :db, *r, k: :dk)', anon: '(a, *)', anon0: '(*)', kwrest: '(a, *r, **o)', nokw: '(a, *r, **nil)', blk: '(a, *r, &blk)',
}
CALLS = {
  push1: '*x, 4', push2: '*x, 4, 5', pre: '0, *x, 4', pre2: '0, 1, *x, 4', two: '*x, *y', mid: '0, *x, 4, *y',
  kwpushm: '*x, 4, k: ident(9)', kwprem: '0, *x, 4, k: ident(9)',
  kwpush: '*x, 4, k: 9', kwpre: '0, *x, 4, k: 9', kwmeth: '*x, k: ident(9)', plain: '*x', selfish: '*x, x',
}
ARRAYS = {
  a0: [], a1: [1], a2: [1, 2], a3: [1, 2, 3], a15: (1..15).to_a, a16: (1..16).to_a, a40: (1..40).to_a,
  frozen: [1, 2, 3].freeze, sub: Sub.new([1, 2, 3]), subfrozen: Sub.new([1, 2, 3]).freeze, to_a: ToA.new([1, 2, 3].freeze),
  nilv: nil, scalar: 7, hashlast: [1, { k: 3 }], rk: [1, Hash.ruby2_keywords_hash({ k: 3 })], rk0: [1, 2, Hash.ruby2_keywords_hash({})],
  range: (1..3), shared: (1..40).to_a[3, 30],
}
def ident(x) = x
class T
  def ident(x) = x
  CALLEES.each do |n, sig|
    locals = sig.scan(/\b[abryzko]\b/).uniq - []
    locals = locals.select { |l| sig =~ /(?<![:\w])\*{0,2}#{l}(?=[\s,):=]|$)/ }.uniq
    vals = locals.map { |l| l }.join(', ')
    vals = (n == :anon || n == :anon0) ? "#{n == :anon ? 'a, ' : ''}[*]" : vals
    # small: inlinable. mut: mutates its rest array, which the caller must never see. big: not inlined.
    eval "def small_#{n}#{sig} = [#{vals}]"
    eval "def mut_#{n}#{sig}; #{locals.include?('r') ? 'r << :m; r.shift; r[0] = :z; ' : ''}[#{vals}]; end"
    eval "def big_#{n}#{sig}; q = 0; #{"q += 1; " * 300}[q, #{vals}]; end"
  end
end
t = T.new
CALLEES.each_key do |n|
  CALLS.each do |cn, args|
    %w[small mut big].each do |k|
      res = ARRAYS.map do |an, a|
        m = :"c_#{k}_#{n}_#{cn}_#{an}"
        T.class_eval "def #{m}(x, y) = #{k}_#{n}(#{args})"
        run = ->(a, b) do
          before = show(a.is_a?(ToA) ? a.to_a : a)
          r = begin; show(t.__send__(m, a, b)); rescue ArgumentError, TypeError, FrozenError => e; "#{e.class}: #{e.message}"; end
          after = show(a.is_a?(ToA) ? a.to_a : a)
          r + (before == after ? '' : " CALLER CHANGED #{before} -> #{after}")
        end
        all = Array.new(6) { run.(a, [8, 9]) }        # specialize on this array's length
        all << run.(a, [8]) << run.([1, 2, 3, 4, 5], [8, 9]) << run.([1, { k: 3 }], []) # then miss it
        all << run.([5, Hash.ruby2_keywords_hash({ k: 1 })], [8, 9])
        "#{an}=#{all.uniq.join(' ; ')}"
      end
      out "c_#{k}_#{n}_#{cn}", res.join(' | ')
    end
  end
end
if defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled?
  warn RubyVM::ZJIT.stats.slice(:caller_splat_optimized, :exit_caller_splat_length_mismatch, :exit_caller_splat_ruby2_keywords, :compile_error_out_of_memory).inspect if RubyVM::ZJIT.stats_enabled?
end
