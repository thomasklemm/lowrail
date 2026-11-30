# Differential probe: ActiveModel::Error.generate_message on rails main (base) against the branch (head).
#   ruby -Iactivesupport/lib -Iactivemodel/lib diff_probe.rb BASE_ERROR_RB [SEEDS]
# Both method bodies are loaded into one process under different names and run on the same inputs; the probe
# compares the result (or the exception class and message), every exception-handler call and every Proc
# translation call (its key and options), for every backend x translation placement x options combination.
gem "i18n", ENV["I18N"] if ENV["I18N"]
require "active_support/all"
require "active_model"

base_src = File.read(ARGV.fetch(0))
head_src = File.read(File.expand_path("activemodel/lib/active_model/error.rb", Dir.pwd))
def extract(src) = src[/^    def self\.generate_message\(.*?\n    end\n/m] || abort("no generate_message")
ActiveModel::Error.singleton_class.class_eval(extract(base_src).sub("def self.generate_message", "def generate_message_base"))
ActiveModel::Error.singleton_class.class_eval(extract(head_src).sub("def self.generate_message", "def generate_message_head"))
abort "base and head are identical" if extract(base_src) == extract(head_src)

I18n.enforce_available_locales = false
I18n.available_locales = %i[en pt pt-BR de]

class Person
  include ActiveModel::Validations
  extend ActiveModel::Naming
  attr_accessor :title, :name
  def self.name = "Person"
end
class Admin < Person
  def self.name = "Admin"
end
class Thing # Naming only, no i18n_scope
  extend ActiveModel::Naming
  attr_accessor :title
  def self.name = "Thing"
  def read_attribute_for_validation(a) = public_send(a)
  def self.human_attribute_name(attr, _ = {}) = attr.to_s.humanize
  def model_name = self.class.model_name
end
class ScopedPerson < Person
  def self.name = "ScopedPerson"
  def self.i18n_scope = :activerecord
end

LOG = []
def proc_tr(tag, ret)
  ->(key, **opts) { LOG << [:proc, tag, key.class.name, opts.reject { |k, _| k == :object }.sort_by(&:first).inspect, opts.reject { |k, _| k == :object || k == :default }.sort_by(&:first).inspect]; ret }
end

TYPES = %i[blank too_short custom]
def keys_for(klass, attr, type)
  ks = []
  if klass.respond_to?(:i18n_scope)
    klass.lookup_ancestors.each do |k|
      ks << "#{klass.i18n_scope}.errors.models.#{k.model_name.i18n_key}.attributes.#{attr}.#{type}"
      ks << "#{klass.i18n_scope}.errors.models.#{k.model_name.i18n_key}.#{type}"
    end
    ks << "#{klass.i18n_scope}.errors.messages.#{type}"
  end
  ks << "errors.attributes.#{attr}.#{type}" << "errors.messages.#{type}"
end

def deep_set(h, dotted, v)
  *path, last = dotted.split(".").map(&:to_sym)
  path.inject(h) { |a, k| a[k] ||= {} }[last] = v
end

VALUES = [
  ->(k) { "S:#{k} %{attribute}/%{model}/%{value}" },
  ->(k) { { one: "one:#{k}", other: "other:#{k} %{count}" } },
  ->(k) { proc_tr(k, "P:#{k} %{attribute}") },
  ->(k) { proc_tr(k, nil) },
  ->(k) { :"links.target" },
  ->(k) { "bad %{nope}" },
]

def backends(rng)
  simple = -> { I18n::Backend::Simple.new }
  fb = Class.new(I18n::Backend::Simple) { include I18n::Backend::Fallbacks }
  plural = Class.new(I18n::Backend::Simple) { include I18n::Backend::Pluralization }
  cache = Class.new(I18n::Backend::Simple) { include I18n::Backend::Cache }
  kv = -> { I18n::Backend::KeyValue.new({}, true) }
  {
    "Simple" => -> { [simple.call] },
    "Fallbacks" => -> { [fb.new] },
    "Pluralization" => -> { [plural.new] },
    "Cache" => -> { [cache.new] },
    "KeyValue" => -> { [kv.call] },
    "Chain(Simple,Simple)" => -> { b1, b2 = simple.call, simple.call; [I18n::Backend::Chain.new(b1, b2), b1, b2] },
    "Chain(Fallbacks...)" => -> { b1, b2 = fb.new, fb.new; c = Class.new(I18n::Backend::Chain) { include I18n::Backend::Fallbacks }; [c.new(b1, b2), b1, b2] },
  }
end

HANDLERS = {
  default: nil,
  recording: ->(exc, locale, key, opts) { LOG << [:handler, exc.class.name, locale, key, exc.message]; "HANDLED" },
  raising: ->(exc, *) { raise exc.respond_to?(:to_exception) ? exc.to_exception : exc },
}

def run(name, klass, attr, type, opts)
  obj = klass.new
  obj.title = "t" if obj.respond_to?(:title=)
  LOG.clear
  r = begin
    v = ActiveModel::Error.public_send(name, attr, type, obj, opts.dup)
    [:ok, v.class.name, v.is_a?(Proc) ? :proc : v]
  rescue => e
    [:raise, e.class.name, e.message]
  end
  [r, LOG.dup]
end

seeds = Integer(ARGV[1] || 4000)
diffs = Hash.new { |h, k| h[k] = [] }
cases = 0
backend_defs = backends(nil)
seeds.times do |seed|
  rng0 = Random.new(seed)
  bname, bmake = backend_defs.to_a[seed % backend_defs.size]
  klass = [Person, Admin, ScopedPerson, Thing][rng0.rand(4)]
  attr = [:title, :"contacts[0].title", :base][rng0.rand(3)]
  type = TYPES[rng0.rand(TYPES.size)]
  akey = attr.to_s.remove(/\[\d+\]/)
  ks = keys_for(klass, akey, type)
  setup = lambda do
    rng = Random.new(seed * 7919)
    backend, *parts = bmake.call
    I18n.backend = backend
    I18n.fallbacks = I18n::Locale::Fallbacks.new(:en, "pt-BR": [:pt])
    I18n.cache_store = ActiveSupport::Cache::MemoryStore.new
    stores = parts.empty? ? [backend] : parts
    ks.each do |k|
      %i[en pt pt-BR].each do |loc|
        next unless rng.rand < 0.18
        h = {}
        store = stores[rng.rand(stores.size)]
        v = VALUES[rng.rand(VALUES.size)].call("#{loc}:#{k}")
        v = "S:#{loc}:#{k}" if v.is_a?(Proc) && store.is_a?(I18n::Backend::KeyValue)
        v = "S:#{loc}:#{k}" if v.is_a?(Proc) && ENV["NO_PROC"]
        v = "S:#{loc}:#{k}" if v.is_a?(Proc) && v.call(nil).nil? && k == ks.first && ENV["NO_NIL_PROC_FIRST"]
        deep_set(h, k, v)
        store.store_translations(loc, h)
      end
    end
    stores.first.store_translations(:en, links: { target: "LINKED %{attribute}" }) if rng.rand < 0.7
    stores.first.store_translations(:en, activemodel: { attributes: { person: { title: "Titel" } } }) if rng.rand < 0.3
  end
  opts = {}
  opts[:count] = [1, 5][rng0.rand(2)] if type == :too_short || rng0.rand < 0.2
  case rng0.rand(6)
  when 0 then opts[:message] = "custom %{attribute}"
  when 1 then opts[:message] = :custom
  when 2 then opts[:message] = proc_tr(:message, "from message proc")
  end
  opts[:locale] = :de if rng0.rand < 0.05
  locale = %i[en pt pt-BR][rng0.rand(3)]
  hname, handler = HANDLERS.to_a[rng0.rand(HANDLERS.size)]
  old = I18n.exception_handler
  I18n.exception_handler = handler if handler
  begin
    I18n.with_locale(locale) do
      setup.call
      a = run(:generate_message_base, klass, attr, type, opts)
      setup.call
      b = run(:generate_message_head, klass, attr, type, opts)
      cases += 1
      next if a == b
      kind = if a[0] != b[0] then :result
      elsif a[1].reject { _1[0] == :proc } != b[1].reject { _1[0] == :proc } then :handler_calls
      elsif a[1].select { _1[0] == :proc }.uniq.sort_by(&:inspect) == b[1].select { _1[0] == :proc }.uniq.sort_by(&:inspect) then :proc_call_count_only
      elsif a[1].select { _1[0] == :proc }.map { _1.values_at(1, 2, 4) }.uniq.sort_by(&:inspect) == b[1].select { _1[0] == :proc }.map { _1.values_at(1, 2, 4) }.uniq.sort_by(&:inspect) then :proc_default_option_only
      else :proc_options
      end
      diffs[kind] << [seed, bname, klass.name, attr, type, opts.keys, locale, hname, a, b]
    end
  ensure
    I18n.exception_handler = old
  end
end
puts "i18n #{I18n::VERSION}, cases: #{cases}"
diffs.each do |kind, list|
  puts "#{kind}: #{list.size}"
  list.first(4).each { |d| puts "  " + d.inspect[0, 1500] }
end
if (list = diffs[:proc_call_count_only]).any?
  deltas = list.map { |d| d[9][1].count { _1[0] == :proc } - d[8][1].count { _1[0] == :proc } }
  puts "proc calls head - base: #{deltas.tally.sort.to_h}"
end
puts "differences: #{diffs.values.sum(&:size)}"
