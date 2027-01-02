# Differential cases: every ordered combination of up to 3 class features, on parent/child, several instance uses.
# Then the same features added after the class was first used, and instances copied, extended or changed after they were built.
# Prints one line per case. Ruby 2.4 syntax. BUNDLE_GEMFILE=TREE's Gemfile ruby -rbundler/setup ams_fuzz.rb
require 'logger'; require 'active_support/all'; require 'active_model_serializers'
ActiveModelSerializers.logger = Logger.new(nil)
warn "lib: #{$LOADED_FEATURES.grep(%r{active_model/serializer\.rb}).join(' ')}  BUNDLE_GEMFILE=#{ENV['BUNDLE_GEMFILE']}"
$VERBOSE = nil
class WithUser < ActiveModelSerializers::Model; attributes :id, :current_user; end
class Without < ActiveModelSerializers::Model; attributes :id; end
MODELS = { model_has: WithUser.new(id: 1, current_user: :author), model_not: Without.new(id: 1) }
MM = Module.new { def method_missing(n, *a) n == :current_user ? :mm : super end }
MMR = Module.new { def method_missing(n, *a) object.respond_to?(n) ? object.public_send(n) : super end; def respond_to_missing?(n, p = false) object.respond_to?(n, p) || super end }
PRIV = Module.new { private; def current_user; :concern_private; end }
PUB = Module.new { def current_user; :concern_public; end }
F = {
  private: ->(_) { private; def current_user; :private; end; public },
  protected: ->(_) { protected; def current_user; :protected; end; public },
  public: ->(_) { def current_user; :public; end },
  super: ->(_) { def current_user; super; end },
  undef: ->(_) { def current_user; end; undef_method :current_user },
  mm: ->(_) { def method_missing(n, *a) n == :current_user ? :own_mm : super end },
  inc_mm: ->(_) { include MM }, pre_mm: ->(_) { prepend MM },
  inc_mmr: ->(_) { include MMR }, pre_mmr: ->(_) { prepend MMR },
  rtm_false: ->(_) { def respond_to_missing?(*) false end },
  rt_unary: ->(_) { def respond_to?(n) super end },
  rt_drop: ->(_) { def respond_to?(n, p = false) super(n) || object.respond_to?(n) end },
  rt_hide: ->(_) { def respond_to?(n, p = false) n != :current_user && super end },
  rt_methods: ->(_) { def respond_to?(n, p = false) methods.include?(n) || self.class.private_method_defined?(n) end },
  inc_priv: ->(_) { include PRIV }, pre_priv: ->(_) { prepend PRIV }, inc_pub: ->(_) { include PUB },
  delegate: ->(_) { delegate :name, to: :current_user, allow_nil: true },
  scope: ->(_) { def scope; :own_scope; end },
  alias_mm: ->(_) { alias_method :old_mm, :method_missing; def method_missing(n, *a) n == :zed ? 1 : old_mm(n, *a) end },
  alias_rtm: ->(_) { alias_method :old_rtm, :respond_to_missing?; def respond_to_missing?(n, p = false) n == :zed || old_rtm(n, p) end },
  alias_rt: ->(_) { alias_method :old_rt, :respond_to?; def respond_to?(n, p = false) old_rt(n, p) end },
  ext_before: ->(_) { def initialize(*) extend(PUB); super end },
  ext_after: ->(_) { def initialize(*) super; extend(PUB) end },
  ext_after_mmr: ->(_) { def initialize(*) super; extend(MMR) end },
  frozen: ->(_) { freeze },
  noinit: ->(_) { def initialize(o, *) self.object = o end },
  dmt: ->(_) { respond_to?(:delegate_missing_to) ? delegate_missing_to(:object) : nil },
}
ATTRS = lambda do |_|
  attribute(:block) { current_user }
  attribute(:if_sym, if: :current_user) { 1 }
  attribute(:unless_sym, unless: :current_user) { 1 }
  attribute(:if_str, if: 'current_user') { 1 }
  attribute(:if_def, if: -> { defined?(current_user) }) { 1 }
  attribute(:if_resp, if: -> { respond_to?(:current_user) }) { 1 }
  attribute(:try) { try(:current_user) }
  attributes :current_user
  attribute(:unknown) { nope }
end
OPTS = { nil: { scope: nil, scope_name: :current_user }, alice: { scope: :alice, scope_name: :current_user }, other: { scope: :alice, scope_name: :viewer }, none: { scope: :alice } }
def one(k, m, o)
  s = k.new(m, o.dup)
  k._attributes_data.map { |n, a| "#{n}=" + (begin; a.excluded?(s) ? '-' : a.value(s).inspect; rescue NameError, ArgumentError, SystemStackError, FrozenError => e; e.class.name; end) }.join(',')
rescue NameError, ArgumentError, RuntimeError, SystemStackError => e
  "new:#{e.class}"
end
FrozenError = Class.new(RuntimeError) unless defined?(FrozenError)
def run(label, k, order)
  MODELS.each { |mn, m| puts "#{label} #{mn} " + order.map { |o| "#{o}[#{one(k, m, OPTS[o])}]" }.join(' ') }
end
names = F.keys
orders = [%i[none alice other nil none], %i[nil none other alice]]
combos = names.map { |n| [n] } + names.permutation(2).to_a
combos.each do |c|
  orders.each_with_index do |order, i|
    # same class
    k = Class.new(ActiveModel::Serializer); k.class_exec(k, &ATTRS)
    begin; c.each { |f| k.class_exec(k, &F[f]) }; rescue StandardError => e; puts "#{c} def #{e.class}"; next; end
    run("same #{c.join('+')} o#{i}", k, order)
    # parent has the first features and is used first, child has the last
    next if c.size < 2 || c.first == :frozen
    pa = Class.new(ActiveModel::Serializer); pa.class_exec(pa, &ATTRS); pa.class_exec(pa, &F[c[0]])
    order.each { |o| one(pa, MODELS[:model_has], OPTS[o]) } if i == 0
    ch = Class.new(pa); begin; ch.class_exec(ch, &F[c[1]]); rescue StandardError; next; end
    run("child #{c.join('+')} o#{i}", ch, order)
    run("parent #{c.join('+')} o#{i}", pa, order)
  end
end

def value(k, s)
  k._attributes_data.map { |n, a| "#{n}=" + (begin; a.excluded?(s) ? '-' : a.value(s).inspect; rescue StandardError, SystemStackError => e; e.class.name; end) }.join(',')
end
LATE = F.merge(
  pre_rtm_false: ->(_) { prepend(Module.new { def respond_to_missing?(*) false end }) },
  pre_rt_drop: ->(_) { prepend(Module.new { def respond_to?(n, p = false) super(n) end }) },
  pre_plain: ->(_) { prepend(Module.new { def name; end }) },
  pre_scope: ->(_) { prepend(Module.new { def scope(admin: false) admin end }) }
)
names.product(LATE.keys).each do |early, late|
  next if early == :frozen
  [:same, :child, :child_late, :parent_late].each do |where|
    pa = Class.new(ActiveModel::Serializer); pa.class_exec(pa, &ATTRS)
    begin; pa.class_exec(pa, &F[early]); rescue StandardError; next; end
    k = where == :same ? pa : Class.new(pa)
    MODELS.each_value { |m| OPTS.each_value { |o| one(pa, m, o); one(k, m, o) unless where == :child } }
    target = where == :parent_late ? pa : k
    begin; target.class_exec(target, &LATE[late]); rescue StandardError; next; end
    run("late #{where} #{early}+#{late}", k, %i[nil none alice other])
  end
end
OPS = {
  dup: ->(s) { s.dup }, dup2: ->(s) { s.dup.dup }, clone: ->(s) { s.clone }, clone_dup: ->(s) { s.clone.dup }, dup_clone: ->(s) { s.dup.clone },
  freeze: ->(s) { s.freeze }, freeze_dup: ->(s) { s.freeze.dup }, deep_dup: ->(s) { s.deep_dup },
  extend: ->(s) { s.extend(Module.new) }, extend_mmr: ->(s) { s.extend(MMR) }, extend_mm: ->(s) { s.extend(MM) }, extend_pub: ->(s) { s.extend(PUB) }, extend_priv: ->(s) { s.extend(PRIV) },
  extend_dup: ->(s) { s.extend(MMR).dup }, dup_extend: ->(s) { s.dup.extend(MMR) }, own_def: ->(s) { def s.current_user; :own_singleton; end; s },
  own_scope: ->(s) { s.scope = :changed; s }, call_args: ->(s) { s.define_singleton_method(:scope) { |admin: :no| admin }; s }
}
CALLS = { args: ->(s) { s.current_user(1) }, kwargs: ->(s) { s.current_user(admin: true) }, nil_arg: ->(s) { s.current_user(nil) }, block: ->(s) { s.current_user { 1 } },
  send: ->(s) { s.send(:current_user) }, public_send: ->(s) { s.public_send(:current_user) }, method: ->(s) { s.method(:current_user).call }, try: ->(s) { s.try(:current_user) }, other: ->(s) { s.viewer(1) } }
names.each do |f|
  k = Class.new(ActiveModel::Serializer); k.class_exec(k, &ATTRS)
  begin; k.class_exec(k, &F[f]); rescue StandardError; next; end
  MODELS.each do |mn, m|
    OPTS.each do |on, o|
      OPS.each { |opn, op| s = begin; op.call(k.new(m, o.dup)); rescue StandardError, SystemStackError => e; e.class; end; puts "op #{f} #{mn} #{on} #{opn} #{s.is_a?(Class) ? s : value(k, s)}" }
      CALLS.each { |cn, c| puts "call #{f} #{mn} #{on} #{cn} #{(begin; c.call(k.new(m, o.dup)); rescue StandardError, SystemStackError => e; e.class; end).inspect}" }
    end
  end
end
