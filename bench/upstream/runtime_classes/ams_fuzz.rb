# Differential cases: every ordered combination of up to 3 class features, on parent/child, several instance uses.
# Prints one line per case. Ruby 2.4 syntax. ruby -ITREE/lib fuzz.rb
require 'logger'; require 'active_support/all'; require 'active_model_serializers'
ActiveModelSerializers.logger = Logger.new(nil)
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
end
OPTS = { nil: { scope: nil, scope_name: :current_user }, alice: { scope: :alice, scope_name: :current_user }, other: { scope: :alice, scope_name: :viewer }, none: { scope: :alice } }
def one(k, m, o)
  s = k.new(m, o.dup)
  k._attributes_data.map { |n, a| "#{n}=" + (begin; a.excluded?(s) ? '-' : a.value(s).inspect; rescue NameError, ArgumentError, SystemStackError, FrozenError => e; e.class.name; end) }.join(',')
rescue NameError, ArgumentError, RuntimeError => e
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
