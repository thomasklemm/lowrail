# Lazy replacements for an array enum's mapping, compared with the eager one through each way apps read a Hash.
# usage: BUNDLE_GEMFILE=<rails>/Gemfile bundle exec ruby lazy_probe.rb
require "active_record"
require "action_view"
require "json"
require "yaml"

ActiveRecord.enum_array_uses_column_type = true
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :role; t.integer :level } }

UNKNOWN = Object.new.freeze

# The table holds the right keys from the start. Every public method a Hash answers in Ruby loads the values first,
# except those that only need the keys.
class LazyMapping < ActiveSupport::HashWithIndifferentAccess
  KEY_ONLY = %i[keys each_key key? has_key? include? member? size length count empty? any? none?].freeze
  KEEP = %i[__id__ __send__ object_id class is_a? kind_of? instance_of? singleton_class method methods respond_to?
    define_singleton_method instance_variable_get instance_variable_set instance_variable_defined? equal? !].freeze

  def self.build(labels, &values)
    new.tap do |hash|
      labels.each { |label| hash.send(:regular_writer, label, UNKNOWN) }
      hash.instance_variable_set(:@values, values)
    end
  end

  (ActiveSupport::HashWithIndifferentAccess.public_instance_methods - KEY_ONLY - KEEP).each do |name|
    define_method(name) do |*args, **options, &block|
      if @values
        values, @values = @values, nil
        values.call.each_pair { |k, v| regular_writer(k, v) }
      end
      options.empty? ? super(*args, &block) : super(*args, **options, &block)
    end
  end
end

class ProxyMapping < BasicObject
  def initialize(labels, &values) = (@labels, @values = labels, values)
  def keys = @labels
  def is_a?(mod) = __target__.is_a?(mod)
  def respond_to?(...) = __target__.respond_to?(...)
  def ==(other) = __target__ == other
  def method_missing(...) = __target__.public_send(...)
  def respond_to_missing?(...) = true
  def __target__ = @target ||= @values.call
end

class User < ActiveRecord::Base
  enum :role, [:member, :admin]
  enum :level, [:low, :high]
end

Labels = { "role" => %w[member admin], "level" => %w[low high] }
Eager = ->(name) { User.defined_enums[name] }
DESIGNS = {
  lazy_hash: ->(name) { LazyMapping.build(Labels[name]) { Eager[name] } },
  proxy: ->(name) { ProxyMapping.new(Labels[name]) { Eager[name] } },
}

def splat(**options) = options
def pattern(hash) = (hash in Hash) ? "Hash" : "no Hash"
view = ActionView::Base.empty

READS = {
  "keys" => ->(h) { h.keys },
  "[]" => ->(h) { h[h.keys.last.to_sym] },
  "fetch" => ->(h) { h.fetch(h.keys.last) },
  "map" => ->(h) { h.map { |k, v| [k, v] } },
  "to_a" => ->(h) { h.to_a },
  "options_for_select" => ->(h) { view.options_for_select(h) },
  "to_json" => ->(h) { h.to_json },
  "h == eager" => ->(h) { h == EAGER.to_h },
  "merge" => ->(h) { h.merge("x" => 9) },
  "invert" => ->(h) { h.invert },
  "dup" => ->(h) { h.dup.to_a },
  "symbolize_keys" => ->(h) { h.symbolize_keys },
  "frozen?" => ->(h) { h.frozen? },
  "{}.merge(h)" => ->(h) { {}.merge(h) },
  "{}.update(h)" => ->(h) { {}.update(h) },
  "{}.replace(h)" => ->(h) { {}.replace(h) },
  "{ **h }" => ->(h) { { **h } },
  "call(**h)" => ->(h) { splat(**h) },
  "Hash[h]" => ->(h) { Hash[h] },
  "Hash(h)" => ->(h) { Hash(h).then { |x| {}.merge(x) } },
  "plain == h" => ->(h) { EAGER.to_h == h },
  "[plain] == [h]" => ->(h) { [EAGER.to_h] == [h] },
  "plain.eql?(h)" => ->(h) { EAGER.to_h.eql?(h) },
  "plain >= h" => ->(h) { EAGER.to_h >= h },
  "JSON.generate(h)" => ->(h) { JSON.generate(h) },
  "JSON.generate(a: h)" => ->(h) { JSON.generate({ a: h }) },
  "Marshal round trip" => ->(h) { Marshal.load(Marshal.dump(h)).to_a },
  "YAML.dump" => ->(h) { YAML.dump(h.to_h) },
  "case when Hash" => ->(h) { case h when Hash then "Hash" else "other" end },
  "in Hash" => ->(h) { pattern(h) },
  "in { key: }" => ->(h) { h.symbolize_keys => { **rest }; rest },
  "[h].to_json" => ->(h) { [h].to_json },
  "enum declared with h" => ->(h) { Class.new(ActiveRecord::Base) { self.table_name = "users"; enum :role, h }.roles },
  "Ractor.shareable?" => ->(h) { Ractor.shareable?(h) },
  "make_shareable" => ->(h) { Ractor.make_shareable(h).to_a },
}

result = ->(read, h) do
  value = read.(h)
  value.inspect.gsub(/#<Object:0x\h+>/, "UNKNOWN")
rescue Exception => e
  "#{e.class}: #{e.message.lines.first.chomp[0, 90]}"
end

%w[role level].each do |name|
  EAGER = Eager[name] unless defined?(EAGER) && EAGER.equal?(Eager[name])
  puts "== #{name} (#{User.type_for_attribute(name).type}) eager: #{EAGER.class} #{EAGER}"
  DESIGNS.each do |design, build|
    wrong = READS.filter_map do |label, read|
      expected = result.(read, Eager[name])
      got = result.(read, build.(name))
      "  #{label}\n    eager #{expected}\n    lazy  #{got}" if got != expected
    end
    puts "-- #{design}: #{wrong.size} of #{READS.size} reads differ", wrong
  end
end
