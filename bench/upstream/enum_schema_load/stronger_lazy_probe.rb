# frozen_string_literal: true
# Stronger prototypes for lazy enum mapping, tested against all 35 reads in lazy_probe.rb
# plus extra reads and booting without a table.
require "active_record"
require "action_view"
require "json"
require "yaml"
require "pp"

ActiveRecord.enum_array_uses_column_type = true
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false

# 1. Stronger LazyHash: no Proc ivar, implements marshal_dump/marshal_load,
#    tries to lie about frozen? vs real freeze.
class StrongerLazyHash < ActiveSupport::HashWithIndifferentAccess
  KEY_ONLY = %i[keys each_key key? has_key? include? member? size length count empty? any? none?].freeze
  KEEP = %i[__id__ __send__ object_id class is_a? kind_of? instance_of? singleton_class method methods respond_to?
    define_singleton_method instance_variable_get instance_variable_set instance_variable_defined? equal? !
    marshal_dump marshal_load frozen? freeze regular_writer].freeze

  UNKNOWN = Object.new.freeze

  def self.build(model, name, mapping)
    h = allocate
    h.instance_variable_set(:@model, model)
    h.instance_variable_set(:@name, name)
    h.instance_variable_set(:@mapping, mapping)
    h.instance_variable_set(:@loaded, false)
    mapping.labels.each { |label| h.__send__(:regular_writer, label, UNKNOWN) }
    h
  end

  def frozen?
    true
  end

  def dup
    __load__
    to_h.with_indifferent_access
  end

  def marshal_dump
    __load__
    to_h
  end

  def marshal_load(data)
    data.each { |k, v| regular_writer(k, v) }
    @loaded = true
  end

  (ActiveSupport::HashWithIndifferentAccess.public_instance_methods - KEY_ONLY - KEEP - %i[dup]).each do |meth|
    define_method(meth) do |*args, **options, &block|
      __load__
      options.empty? ? super(*args, &block) : super(*args, **options, &block)
    end
  end

  private
    def __load__
      return if @loaded
      @loaded = true
      @mapping.for_model(@model, @name).each_pair { |k, v| regular_writer(k, v) }
    end
end

# 2. Stronger ProxyMapping (< BasicObject):
#    - Frozen and Ractor-shareable from creation! (holds only Class, frozen String, frozen Data)
#    - No Proc ivar, no mutable @target cache
#    - Key-only methods delegate to @mapping.names (exact indifferent access, no DB query)
#    - Implements marshal_dump / marshal_load
#    - Implements freeze / frozen? properly so Ractor.make_shareable succeeds
class FrozenBasicProxy < BasicObject
  KEY_ONLY = %i[keys each_key key? has_key? include? member? size length count empty? any? none?].freeze

  KERNEL_FREEZE = ::Kernel.instance_method(:freeze)
  KERNEL_FROZEN = ::Kernel.instance_method(:frozen?)

  def initialize(model, name, mapping)
    @model = model
    @name = name
    @mapping = mapping
    KERNEL_FREEZE.bind_call(self)
  end

  KEY_ONLY.each do |meth|
    define_method(meth) do |*args, **kwargs, &block|
      if kwargs.empty?
        @mapping.names.public_send(meth, *args, &block)
      else
        @mapping.names.public_send(meth, *args, **kwargs, &block)
      end
    end
  end

  def freeze = self
  def frozen? = KERNEL_FROZEN.bind_call(self)

  def is_a?(mod) = __target__.is_a?(mod)
  alias_method :kind_of?, :is_a?
  def instance_of?(mod) = __target__.instance_of?(mod)
  def respond_to?(...) = __target__.respond_to?(...)
  def ==(other) = __target__ == other
  def eql?(other) = __target__.eql?(other)
  def hash = __target__.hash
  def class = __target__.class

  def marshal_dump
    __target__
  end

  def marshal_load(target)
    @target = target
  end

  def method_missing(meth, *args, **kwargs, &block)
    if kwargs.empty?
      __target__.public_send(meth, *args, &block)
    else
      __target__.public_send(meth, *args, **kwargs, &block)
    end
  end

  def respond_to_missing?(...) = true

  def __target__
    @target || @mapping.for_model(@model, @name)
  end
end

# 3. Same FrozenProxy but inheriting from Object (to see if BasicObject vs Object matters)
class FrozenObjectProxy
  KEY_ONLY = %i[keys each_key key? has_key? include? member? size length count empty? any? none?].freeze

  def initialize(model, name, mapping)
    @model = model
    @name = name
    @mapping = mapping
    freeze
  end

  KEY_ONLY.each do |meth|
    define_method(meth) do |*args, **kwargs, &block|
      if kwargs.empty?
        @mapping.names.public_send(meth, *args, &block)
      else
        @mapping.names.public_send(meth, *args, **kwargs, &block)
      end
    end
  end

  def is_a?(mod) = __target__.is_a?(mod)
  alias_method :kind_of?, :is_a?
  def instance_of?(mod) = __target__.instance_of?(mod)
  def respond_to?(...) = __target__.respond_to?(...)
  def ==(other) = __target__ == other
  def eql?(other) = __target__.eql?(other)
  def hash = __target__.hash
  def class = __target__.class
  def to_hash = __target__
  def to_h = __target__.to_h
  def to_a = __target__.to_a
  def to_s = __target__.to_s
  def inspect = __target__.inspect
  def dup = __target__.dup
  def clone(...) = __target__.clone(...)
  def to_json(...) = __target__.to_json(...)
  def as_json(...) = __target__.as_json(...)

  def marshal_dump
    __target__
  end

  def marshal_load(target)
    @target = target
  end

  def method_missing(meth, *args, **kwargs, &block)
    if kwargs.empty?
      __target__.public_send(meth, *args, &block)
    else
      __target__.public_send(meth, *args, **kwargs, &block)
    end
  end

  def respond_to_missing?(...) = true

  def __target__
    @target || @mapping.for_model(@model, @name)
  end
end

# Test booting without table first!
class BootUser < ActiveRecord::Base
  self.table_name = "users"
  enum :role, [:member, :admin]
  enum :level, [:low, :high]
end

puts "=== Booting without table check ==="
mapping_role = BootUser._enum_mappings["role"]
mapping_level = BootUser._enum_mappings["level"]
Ractor.make_shareable(mapping_role)
Ractor.make_shareable(mapping_level)

{
  stronger_lazy_hash: StrongerLazyHash.build(BootUser, "role", mapping_role),
  frozen_basic_proxy: FrozenBasicProxy.new(BootUser, "role", mapping_role),
  frozen_object_proxy: FrozenObjectProxy.new(BootUser, "role", mapping_role),
}.each do |name, obj|
  puts "#{name}: keys=#{obj.keys.inspect}, key?(:admin)=#{obj.key?(:admin)}, schema_loaded?=#{BootUser.send(:schema_loaded?)}, shareable?=#{Ractor.shareable?(obj)}"
end

# Now create table and run ALL 35 reads from lazy_probe.rb + extra reads
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :role; t.integer :level } }

Eager = ->(name) { BootUser.defined_enums[name] }
DESIGNS = {
  stronger_lazy_hash: ->(name) { StrongerLazyHash.build(BootUser, name, BootUser._enum_mappings[name]) },
  frozen_basic_proxy: ->(name) { FrozenBasicProxy.new(BootUser, name, BootUser._enum_mappings[name]) },
  frozen_object_proxy: ->(name) { FrozenObjectProxy.new(BootUser, name, BootUser._enum_mappings[name]) },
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
  "h == eager" => ->(h) { h == $EAGER.to_h },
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
  "plain == h" => ->(h) { $EAGER.to_h == h },
  "[plain] == [h]" => ->(h) { [$EAGER.to_h] == [h] },
  "plain.eql?(h)" => ->(h) { $EAGER.to_h.eql?(h) },
  "plain >= h" => ->(h) { $EAGER.to_h >= h },
  "JSON.generate(h)" => ->(h) { JSON.generate(h) },
  "JSON.generate(a: h)" => ->(h) { JSON.generate({ a: h }) },
  "Marshal round trip" => ->(h) { Marshal.load(Marshal.dump(h)).to_a },
  "YAML.dump(h.to_h)" => ->(h) { YAML.dump(h.to_h) },
  "case when Hash" => ->(h) { case h when Hash then "Hash" else "other" end },
  "in Hash" => ->(h) { pattern(h) },
  "in { key: }" => ->(h) { h.symbolize_keys => { **rest }; rest },
  "[h].to_json" => ->(h) { [h].to_json },
  "enum declared with h" => ->(h) { Class.new(ActiveRecord::Base) { self.table_name = "users"; enum :role, h }.roles },
  "Ractor.shareable?" => ->(h) { Ractor.shareable?(h) },
  "make_shareable" => ->(h) { Ractor.make_shareable(h).to_a },
}

EXTRA_READS = {
  "YAML.dump(h)" => ->(h) { YAML.dump(h) },
  "Marshal is Hash" => ->(h) { Hash === Marshal.load(Marshal.dump(h)) },
  "HWIA === h" => ->(h) { ActiveSupport::HashWithIndifferentAccess === h },
  "Enumerable === h" => ->(h) { Enumerable === h },
  "mutate raises FrozenError" => ->(h) { h["x"] = 1 },
  "Object === h" => ->(h) { Object === h },
  "PP.pp(h)" => ->(h) { PP.pp(h, +"") },
  "Hash.try_convert(h)" => ->(h) { Hash.try_convert(h)&.to_h },
  "h.is_a?(Hash)" => ->(h) { h.is_a?(Hash) },
  "h.class" => ->(h) { h.class },
  "h.in?([eager])" => ->(h) { h.in?([$EAGER]) },
  "h.deep_dup.class" => ->(h) { h.deep_dup.class },
}

result = ->(read, h) do
  value = read.(h)
  value.inspect.gsub(/#<Object:0x\h+>/, "UNKNOWN")
rescue Exception => e
  "#{e.class}: #{e.message.lines.first.chomp[0, 90]}"
end

%w[role level].each do |name|
  $EAGER = Eager[name]
  puts "\n== #{name} (#{BootUser.type_for_attribute(name).type}) eager: #{$EAGER.class} #{$EAGER}"
  DESIGNS.each do |design, build|
    wrong = READS.filter_map do |label, read|
      expected = result.(read, $EAGER)
      got = result.(read, build.(name))
      "  #{label}\n    eager #{expected}\n    lazy  #{got}" if got != expected
    end
    puts "-- #{design}: #{wrong.size} of #{READS.size} original reads differ", wrong

    extra_wrong = EXTRA_READS.filter_map do |label, read|
      expected = result.(read, $EAGER)
      got = result.(read, build.(name))
      "  #{label}\n    eager #{expected}\n    lazy  #{got}" if got != expected
    end
    puts "-- #{design}: #{extra_wrong.size} of #{EXTRA_READS.size} extra reads differ", extra_wrong
  end
end
