# frozen_string_literal: true

# ZSC1 correctness: singleton classes on Hash/Array/String receivers created before and after ZJIT compiled the
# senders, in every way Ruby makes them. Prints one line per case with its results; run under the interpreter and
# under ZJIT (any ZJIT_SC_MODE, --zjit-call-threshold, --zjit-max-versions) and compare the output.
#
#   ruby bench/upstream/zsc1/correctness.rb > interp.txt
#   ZJIT_SC_MODE=7 ruby --zjit --zjit-call-threshold=1 bench/upstream/zsc1/correctness.rb | diff interp.txt -
ROUNDS = 60
$results = {}
def record(name, value) = ($results[name] ||= []) << value

# Hot readers, compiled early: an ISEQ send, a cfunc, a variadic cfunc, an attr_reader-like Struct, and a call.
def read(h) = h[:a]
def fetch(h) = h.fetch(:a, :none)
def size_of(c) = c.size
def keyq(h) = h.key?(:a)
def upcase(s) = s.upcase
def first_of(a) = a.first
def twice(h) = [h[:a], h[:a]]
def call_it(pr) = pr.call(1)

module OverrideRead
  def [](k) = :"module_#{k}"
end
module Later; end

# Compile the readers on plain receivers first, so the first singleton classes below invalidate compiled code
300.times { |i| read({ a: i }); fetch({ a: i }); size_of([i]); keyq({ a: i }); upcase(+"w"); first_of([i]); twice({ a: i }) }

ROUNDS.times do |i|
  plain = { a: i }
  record "plain read", [read(plain), fetch(plain), size_of(plain), keyq(plain)]

  # Singleton method that does not shadow anything (the http_accept_language shape)
  env = { a: i }
  def env.extra = :extra
  record "non-shadowing singleton", [read(env), fetch(env), size_of(env), env.extra]

  # Shadowing singleton method defined after the readers were compiled
  shadow = { a: i }
  def shadow.[](k) = :"singleton_#{k}"
  def shadow.size = -1
  record "shadowing def", [read(shadow), size_of(shadow), fetch(shadow)]

  # define_singleton_method, and between two sends in one method
  between = { a: i }
  first = read(between)
  between.define_singleton_method(:[]) { |k| :"between_#{k}" }
  record "singleton between sends", [first, read(between), twice(between)]

  # extend, prepend and include into the singleton class
  ext = { a: i }.extend(OverrideRead)
  pre = { a: i }
  pre.singleton_class.prepend(OverrideRead)
  inc = { a: i }
  inc.singleton_class.include(OverrideRead)
  record "extend/prepend/include", [read(ext), read(pre), read(inc)]

  # A module changed after extend: Later gains [] only after round 30
  late = { a: i }.extend(Later)
  Later.define_method(:[]) { |k| :"later_#{k}" } if i == 30
  record "module changed after extend", read(late)

  # method_missing and respond_to_missing? in a singleton class
  mm = { a: i }
  def mm.method_missing(name, *) = name == :zz ? :mm_zz : super
  def mm.respond_to_missing?(name, priv = false) = name == :zz || super
  record "method_missing", [mm.zz, mm.respond_to?(:zz), read(mm)]

  # clone keeps the singleton class, dup does not
  src = { a: i }
  def src.[](k) = :"src_#{k}"
  record "clone/dup", [read(src.clone), read(src.dup), read(src.clone(freeze: true))]

  # Arrays and Strings
  arr = [i, 2]
  def arr.first = :singleton_first
  str = +"s#{i}"
  def str.upcase = "SINGLETON"
  record "array/string", [first_of([i, 2]), first_of(arr), upcase(+"x#{i}"), upcase(str), size_of([1, 2, 3])]

  # A singleton made in a block the hot method calls
  maker = { a: i }
  pr = proc { |_| def maker.[](k) = :"proc_#{k}" }
  record "singleton from a proc call", [read(maker), call_it(pr), read(maker)]

  GC.compact if i % 20 == 10 && GC.respond_to?(:compact)
end

# A reader compiled with plain receivers only, invalidated by an unrelated singleton class, recompiled (with the
# class check under ZJIT_SC_MODE=2), then given a receiver whose singleton class shadows the method it calls
def guarded_read(h) = h[:a] + 0
3.times do |phase|
  200.times { |i| record "guarded site, plain", guarded_read({ a: i }) if i % 50 == 0 }
  other = {}
  def other.unrelated = nil
  200.times { |i| guarded_read({ a: i }) }
  victim = { a: 1 }
  victim.define_singleton_method(:[]) { |_k| 41 + phase }
  record "guarded site meets a shadowing singleton", guarded_read(victim)
end

# The receiver's type is known from a literal, so no type guard checks it; a callee gives it a singleton class
# between its creation and the send
def literal_read(pr)
  h = { a: 1 }
  pr.call(h)
  [h[:a], h.fetch(:a), h.key?(:a)]
end
noop = proc { |_| }
shadowing = proc do |h|
  h.define_singleton_method(:[]) { |_k| :literal_shadow }
  h.define_singleton_method(:fetch) { |_k| :fetch_shadow }
  h.define_singleton_method(:key?) { |_k| :key_shadow }
end
3.times do
  300.times { literal_read(noop) }
  other = []
  def other.unrelated = nil
  x = {}
  def x.unrelated = nil
  300.times { literal_read(noop) }
  record "known type, singleton made by a callee", [literal_read(noop), literal_read(shadowing), literal_read(noop)]
end

# Other specializations: attr_reader, attr_writer, a Struct member and Proc#call, warmed on plain receivers,
# then given receivers whose singleton classes shadow the method
class Box
  attr_accessor :v
  def initialize(v) = @v = v
end
Pt = Struct.new(:x)
def box_read(b) = b.v
def box_write(b, v) = (b.v = v; b.instance_variable_get(:@v))
def pt_read(pt) = pt.x
def pr_call(pr) = pr.call
3.times do |phase|
  300.times { |i| box_read(Box.new(i)); box_write(Box.new(i), i); pt_read(Pt.new(i)); pr_call(proc { i }) }
  b = Box.new(1)
  def b.v = :box_singleton
  w = Box.new(1)
  def w.v=(x)
    @v = :"written_#{x}"
  end
  pt = Pt.new(1)
  def pt.x = :pt_singleton
  pr = proc { :proc_plain }
  def pr.call = :proc_singleton
  record "attr/struct/proc", [box_read(Box.new(phase)), box_read(b), box_write(w, phase), box_write(Box.new(0), phase),
    pt_read(Pt.new(phase)), pt_read(pt), pr_call(proc { phase }), pr_call(pr)]
end

# Refinements: a refined Hash#[] is used only where the refinement is active
module RefineHash
  refine(Hash) { def [](k) = :"refined_#{k}" }
end
module UsesRefinement
  using RefineHash
  def self.read(h) = h[:a]
end
ROUNDS.times { |i| record "refinement", [UsesRefinement.read({ a: i }), read({ a: i })] }

# Ractors: a Hash with a singleton class built and read inside a Ractor
if defined?(Ractor) && ENV["ZSC_RACTOR"] != "0"
  r = Ractor.new do
    out = []
    20.times do |i|
      h = { a: i }
      def h.[](k) = :ractor
      out << [h[:a], { a: i }[:a]]
    end
    out
  end
  record "ractor", r.respond_to?(:value) ? r.value : r.take
end

$results.each { |name, values| puts "#{name}: #{values.inspect}" }
if ENV["ZSC_STATS"] && defined?(RubyVM::ZJIT) && RubyVM::ZJIT.respond_to?(:stats)
  s = RubyVM::ZJIT.stats
  warn %i[nosc_invalidation_count nosc_invalidation_refused_count nosc_respeculation_count nosc_extra_version_count
    singleton_class_seen_guard_count exit_guard_no_singleton_class exit_patchpoint_no_singleton_class
    send_fallback_singleton_class_seen].map { "#{_1}=#{s[_1]}" }.join(" ")
end
