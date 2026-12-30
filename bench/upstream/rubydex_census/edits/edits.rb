# Random edit sequences: an incrementally updated graph against a fresh one.
# ruby edits.rb WORKTREE FEATURES FIRST_SEED COUNT   (FEATURES: core or core,alias,compact,visibility,singleton)
$:.unshift File.join(ARGV[0], "lib")
require "rubydex"
FEATURES = ARGV[1].split(",").map(&:to_sym)
FILES = %w[a b c d].map { "#{_1}.rb" }

SNIPS = {
  core: [
    ->(r) { "class K#{r.rand(3)}; end" },
    ->(r) { i = r.rand(3); "class K#{i} < K#{i + 1}; end" },
    ->(r) { "class K#{r.rand(4)}; def m#{r.rand(2)}; end; end" },
    ->(r) { "module M#{r.rand(3)}; end" },
    ->(r) { "module M#{r.rand(3)}; def m#{r.rand(2)}; end; end" },
    ->(r) { "module M#{r.rand(3)}; V = 1; end" },
    ->(r) { "module M#{r.rand(3)}; class K#{r.rand(3)}; end; end" },
    ->(r) { "module M#{r.rand(3)}; class K#{r.rand(3)}; V = 1; end; end" },
    ->(r) { "module M#{r.rand(3)}; class Sub#{r.rand(2)} < K#{r.rand(4)}; V; end; end" },
    ->(r) { "module M#{r.rand(3)}; p K#{r.rand(4)}; p V; end" },
    ->(r) { i = r.rand(2); "module M#{i}; include M#{i + 1}; end" },
    ->(r) { "class K#{r.rand(4)}; include M#{r.rand(3)}; p V; end" },
    ->(r) { "V = 1" },
    ->(r) { "p K#{r.rand(4)}::V, M#{r.rand(3)}::V" },
    ->(r) { "p M#{r.rand(3)}::K#{r.rand(3)}::V" },
  ],
  alias: [
    ->(r) { "L#{r.rand(2)} = K#{r.rand(4)}" },
    ->(r) { "L2 = L#{r.rand(2)}" },
    ->(r) { "class Kid < L#{r.rand(3)}; V; end" },
    ->(r) { "p L#{r.rand(3)}::V" },
    ->(r) { "class L#{r.rand(3)}::In; end" },
  ],
  compact: [
    ->(r) { "class M#{r.rand(3)}::K#{r.rand(3)}; V; end" },
    ->(r) { "module M#{r.rand(3)}::N; p V; end" },
    ->(r) { "M#{r.rand(3)}::V = 1" },
  ],
  visibility: [
    ->(r) { "module M#{r.rand(3)}; private_constant :V; end" },
    ->(r) { "class K#{r.rand(4)}; private :m#{r.rand(2)}; end" },
  ],
  singleton: [
    ->(r) { "class K#{r.rand(4)}; def self.s; @i = 1; end; end" },
    ->(r) { "def (K#{r.rand(4)}).s; end".delete("()") },
    ->(r) { "class K#{r.rand(4)}; extend M#{r.rand(3)}; end" },
    ->(r) { "class << K#{r.rand(4)}; def t; end; end" },
    ->(r) { "K#{r.rand(4)}.s" },
  ],
  members: [
    ->(r) { "class K#{r.rand(4)}; def self.s; end; private_class_method :s; end" },
    ->(r) { "class K#{r.rand(4)}; @ivar = 1; @@cv = 2; end" },
    ->(r) { "module M#{r.rand(3)}; module_function; def f; end; end" },
    ->(r) { "class K#{r.rand(4)}; class << self; attr_accessor :a; V = 1; def u; V; end; private def w; end; end; end" },
    ->(r) { "class K#{r.rand(4)}; class << self; include M#{r.rand(3)}; alias_method :v, :s; end; end" },
    ->(r) { "class K#{r.rand(4)}; class << self; class << self; def deep; end; end; end; end" },
    ->(r) { "K#{r.rand(4)}.singleton_class.s" },
    ->(r) { "class K#{r.rand(4)}; private_class_method def self.p; end; end" },
  ],
}
POOL = FEATURES.flat_map { SNIPS.fetch(_1) }

# One superclass per class name in one state, else CRuby raises.
def valid?(state)
  state.values.flatten.flat_map { |s| s.scan(/^(module M\d; )?class (\w+) < (\w+)/) }.uniq.group_by { [_1[0], _1[1]] }.all? { _2.size == 1 }
end

def loc(l) = (d = l.to_display; "#{l.uri.delete_prefix("file:///")}:#{d.start_line}:#{d.start_column}")

def snap(g)
  out = {}
  g.declarations.each do |d|
    n = d.name
    defs = d.definitions.map { loc(_1.location) }.sort
    refs = d.respond_to?(:references) ? d.references.map { loc(_1.location) }.sort : []
    next if defs.empty? && refs.empty? # leftovers without content are not observable by lookups of code
    out["decl #{n}"] = d.class.name.delete_prefix("Rubydex::")
    out["defs #{n}"] = defs
    out["backrefs #{n}"] = refs
    out["target #{n}"] = d.target&.name if d.respond_to?(:target)
    out["ancestors #{n}"] = d.ancestors.map(&:name) if d.respond_to?(:ancestors)
    out["visibility #{n}"] = d.visibility if d.respond_to?(:visibility)
  end
  # `K.s` has two references at one place, `K` and `<K>`.
  g.constant_references.group_by { loc(_1.location) }.each { |l, rs| out["ref #{l}"] = rs.map { |r| r.is_a?(Rubydex::ResolvedConstantReference) ? r.declaration.name : "?" }.sort }
  out["diagnostics"] = g.diagnostics.map { "#{_1.rule} #{loc(_1.location)}" }.sort
  out["integrity"] = g.check_integrity.map(&:to_s).sort
  out
end

def put(g, f, snips) = snips ? g.index_source("file:///#{f}", snips.join("\n") + "\n", "ruby") : g.delete_document("file:///#{f}")

def fresh(state, order = state.keys)
  g = Rubydex::Graph.new
  order.each { put(g, _1, state[_1]) if state[_1] }
  g.resolve
  snap(g)
end

def diff(a, b) = (a.keys | b.keys).reject { a[_1] == b[_1] }.map { [_1, a[_1], b[_1]] }

# Runs a program and returns [step, difference] for the first step that differs, or nil. :invalid when a state is not valid Ruby.
def check(init, steps, last_only: false)
  state = init.dup
  return :invalid unless valid?(state)
  g = Rubydex::Graph.new
  state.each { put(g, _1, _2) }
  g.resolve
  steps.each_with_index do |(f, s), i|
    s ? state[f] = s : state.delete(f)
    return :invalid unless valid?(state)
    put(g, f, s); g.resolve
    next if last_only && i < steps.size - 1
    d = diff(snap(g), fresh(state))
    return [i, d] unless d.empty?
  end
  nil
end

# Crashes abort the process, so every check that may crash runs in a child.
def guarded(init, steps, **kw)
  rd, wr = IO.pipe
  pid = fork { rd.close; $stderr.reopen(File.join("/tmp", "edits-err-#{$$}"), "w");  wr.write(Marshal.dump(check(init, steps, **kw))); wr.close; exit!(0) }
  wr.close; data = rd.read; rd.close; Process.wait(pid)
  err = "/tmp/edits-err-#{pid}"; msg = File.exist?(err) ? File.read(err) : ""; File.delete(err) if File.exist?(err)
  return Marshal.load(data) if $?.success? && !data.empty?
  where = msg[/panicked at (\S+?):\d+:?\s*\n(.*)/] ? "#{$1}: #{$2}" : msg.lines.first.to_s.strip
  [steps.size - 1, [["crash #{where[0, 200]}", $?.to_s.sub(/pid \d+ /, ""), nil]]]
end

def kinds(d) = d.map { |k, *| k.start_with?("crash") ? k : k.split.first }.uniq.sort

def shrink(init, steps, want)
  same = ->(i, s) { r = guarded(i, s, last_only: true); r.is_a?(Array) && (kinds(r[1]) & want).any? }
  changed = true
  while changed
    changed = false
    try = lambda { |i, s| next false unless same.(i, s); init, steps = i, s; changed = true }
    (steps.size - 2).downto(0) { |k| try.(init, steps[0...k] + steps[k + 1..]) }
    init.keys.each { |f| try.(init.except(f), steps) }
    init.keys.each { |f| (init[f] || []).each_index { |k| next if init[f].size < 2 || k >= init[f].size; try.(init.merge(f => init[f][0...k] + init[f][k + 1..]), steps) } }
    steps.each_index { |j| f, s = steps[j]; next unless s && s.size > 1
      s.each_index { |k| t = steps.dup; t[j] = [f, s[0...k] + s[k + 1..]]; break if try.(init, t) } }
  end
  [init, steps]
end

PRIORITY = %w[crash integrity ref ancestors target decl defs visibility diagnostics backrefs]
if $0 == __FILE__
  first, count = ARGV[2].to_i, ARGV[3].to_i
  fails = 0; steps_run = 0; order_dep = 0; valid = 0
  (first...first + count).each do |seed|
    r = Random.new(seed)
    file = -> { Array.new(r.rand(1..3)) { POOL.sample(random: r).(r) } }
    init = FILES.to_h { [_1, file.()] }
    steps = Array.new(6) { [FILES.sample(random: r), r.rand(3) == 0 ? nil : file.()] }
    # Drop steps that make the state invalid or delete a missing file.
    state = init.dup
    (init = init.reject { |_, v| v.any? { |s| s =~ /class \w+ </ } }; state = init.dup) unless valid?(state)
    steps = steps.select { |f, s| t = s ? state.merge(f => s) : state.except(f); next false if (!s && !state.key?(f)) || !valid?(t); state = t; true }
    next if steps.empty?
    valid += 1; steps_run += steps.size
    res = guarded(init, steps)
    next unless res.is_a?(Array)
    fails += 1
    i, d = res
    want = [kinds(d).find { _1.start_with?("crash") } || PRIORITY.find { kinds(d).include?(_1) }]
    (puts "## seed #{seed} #{kinds(d).join(",")}"; next) if ENV["NOSHRINK"] # e.g. to compare aborts on main
    init, steps = shrink(init, steps[0..i], want)
    _, d = guarded(init, steps, last_only: true)
    puts "## seed #{seed} #{want.first} #{kinds(d).join(",")}"
    init.each { |f, s| puts "  init #{f}: #{s.join(" | ")}" }
    steps.each { |f, s| puts "  step #{f}: #{s ? s.join(" | ") : "(delete)"}" }
    d.first(6).each { |k, a, b| puts "    #{k}: edited=#{a.inspect} fresh=#{b.inspect}" }
    $stdout.flush
  end
  puts "TOTAL features=#{ARGV[1]} sequences=#{valid} steps=#{steps_run} differing=#{fails}"
end
