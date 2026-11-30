# Differential probe for attribute method definition: run once per Rails tree (BUNDLE_GEMFILE picks it), diff the
# JSON outputs. For every model shape it records each generated method (name, visibility, owner, parameters,
# source location relative to the Rails tree) and the result of calling every generated method that takes no
# argument, the errors raised while defining, and AttributeMethodPattern#method_name for odd names and encodings.
#
#   ruby probe.rb OUT.json
require "bundler/setup"
require "active_record"
require "json"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Migration.verbose = false
ActiveRecord::Schema.define do
  create_table :things do |t|
    t.string :name
    t.integer :status, default: 0
    t.text :settings
    t.decimal :price, precision: 8, scale: 2
    t.datetime :happened_at
    t.boolean :flag
    t.string :type
    t.string :title_was # looks like title's _was method
    t.string :title
    t.string "my col(omg)"
    t.string "with space"
    t.string "ends?"
    t.string "bang!"
    t.string "名前"
    t.string "Capital"
    t.string "_under"
    t.string "id_value"
  end
  create_table :plains do |t|
    t.string :a
  end
  create_table :dangers do |t|
    t.string :save
  end
  create_table :keyless, id: false do |t|
    t.string :code
  end
  create_table :custom_pks, primary_key: :code, id: :string do |t|
    t.string :label
  end
end

class Money < ActiveRecord::Type::Value
  def cast(value) = value && "$#{value}"
end

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true
  alias_attribute :label_alias, :name
end

class Thing < ApplicationRecord
  enum :status, { draft: 0, published: 1 }, prefix: true
  store :settings, accessors: [:color], coder: JSON
  store_accessor :settings, :size
  attribute :price, Money.new
  attribute :virtual, :integer, default: 3
  alias_attribute :nick, :name
  alias_attribute :when, :happened_at
  alias_attribute :odd_alias, "my col(omg)"
  def name_changed? = "user override"
end

class SubThing < Thing
  alias_attribute :sub_nick, :title
  def title = "subclass override"
end

class Plain < ActiveRecord::Base; end
class Danger < ActiveRecord::Base; end
class Keyless < ActiveRecord::Base
  self.table_name = "keyless"
end
class CustomPk < ActiveRecord::Base; end

class ModelOnly
  include ActiveModel::Model
  include ActiveModel::Attributes
  include ActiveModel::Dirty
  attribute :name, :string
  attribute :count, :integer
  attribute :"odd name", :string
  alias_attribute :alias_name, :name
end

class Custom
  include ActiveModel::AttributeMethods
  attribute_method_prefix "reset_", parameters: false
  attribute_method_suffix "_short?", parameters: false
  attribute_method_affix prefix: "clear_", suffix: "!", parameters: false
  attribute_method_suffix "_with", parameters: "a, b = 1"
  attribute_method_prefix "ñ_", parameters: false
  define_attribute_methods :name, "title", :"odd name"
  define_attribute_method "名前"
  alias_attribute :nick, :name
  attr_accessor :name, :title
  def initialize = (@name = "Bob"; @title = "Sir")
  private
    def reset_attribute(a) = "reset #{a}"
    def attribute_short?(a) = send(a).to_s.length < 5
    def clear_attribute!(a) = "clear #{a}"
    def attribute_with(a, *rest) = [a, *rest].inspect
    def ñ_attribute(a) = "enye #{a}"
    def attribute(a) = a.to_s
end

ROOT = File.dirname(Gem.loaded_specs.fetch("activemodel").full_gem_path) + "/"

def describe(mod, owner_label)
  %i[public protected private].flat_map do |vis|
    mod.send("#{vis}_instance_methods", false).map do |m|
      um = mod.instance_method(m)
      file, line = um.source_location
      [m.to_s, vis.to_s, owner_label, um.arity, um.parameters.inspect, [file&.delete_prefix(ROOT), line].inspect,
        um.original_name.to_s]
    end
  end.sort
end

def call_all(record, names)
  names.sort.to_h do |m|
    um = begin
      record.method(m)
    rescue NameError
      next [m, "no method"]
    end
    next [m, "takes args #{um.arity}"] unless um.arity.zero? || um.arity == -1
    value = begin
      record.public_send(m).inspect
    rescue => e
      "#{e.class}: #{e.message}"
    end
    [m, value]
  end
end

out = { errors: {} }
models = [Thing, SubThing, Plain, Keyless, CustomPk]
models.each do |model|
  model.define_attribute_methods
  mod = model.const_get(:GeneratedAttributeMethods, false)
  generated = describe(mod, "#{model.name}::Generated")
  record = model.new
  record.assign_attributes(model.attribute_names.reject { %w[id type code].include?(_1) }.to_h { [_1, nil] }) rescue nil
  record.name = "Bob" if record.respond_to?(:name=)
  out[model.name] = { methods: generated, calls: call_all(record, generated.select { _2 == "public" }.map(&:first)),
    ancestors_with_methods: model.ancestors.grep(ActiveRecord::AttributeMethods::GeneratedAttributeMethods).map(&:inspect).size }
end
begin
  Danger.define_attribute_methods
  out[:errors]["Danger"] = "none"
rescue => e
  out[:errors]["Danger"] = "#{e.class}: #{e.message}"
end
[ModelOnly, Custom].each do |klass|
  mod = klass.send(:generated_attribute_methods)
  generated = describe(mod, "#{klass.name}::Generated")
  record = klass.new
  record.name = "Bob" if klass == ModelOnly
  out[klass.name] = { methods: generated, calls: call_all(record, generated.select { _2 == "public" }.map(&:first)) }
end
out[:custom_with] = Custom.new.name_with(2, 3)

# The name builder itself, over odd names and encodings.
Pattern = ActiveModel::AttributeMethods::ClassMethods::AttributeMethodPattern
patterns = [Pattern.new, Pattern.new(prefix: "reset_"), Pattern.new(suffix: "_was"), Pattern.new(prefix: "ñ_", suffix: "!"),
  Pattern.new(prefix: "a".encode("US-ASCII"), suffix: "b".b)]
to_s_obj = Object.new.tap { def _1.to_s = "custom" }
bad_to_s = Object.new.tap { def _1.to_s = 42 }
names = ["name", :sym, "名前", "\xFF".b, "x".encode("UTF-16LE"), "%s", "%", "", to_s_obj, bad_to_s, nil, 12, "frozen".freeze]
out[:method_name] = patterns.flat_map do |pattern|
  names.map do |name|
    r = pattern.method_name(name)
    [pattern.prefix, pattern.suffix, name.inspect[0, 20], r.inspect, r.encoding.to_s, r.frozen?, r.class.to_s]
  rescue => e
    [pattern.prefix, pattern.suffix, name.inspect[0, 20], "#{e.class}: #{e.message.sub(/0x\h+/, "0x")}"]
  end
end
out[:proxy_namespaces] = ActiveRecord::Base.attribute_method_patterns.map { [_1.proxy_target, ActiveSupport::CodeGenerator::MethodSet::METHOD_CACHES.key?(:"active_model_proxy_#{_1.proxy_target}")] }
out[:method_caches] = ActiveSupport::CodeGenerator::MethodSet::METHOD_CACHES.keys.map(&:to_s).sort
out[:cache_methods] = ActiveSupport::CodeGenerator::MethodSet::METHOD_CACHES.sort_by { _1.to_s }.to_h { |k, m| [k.to_s, m.instance_methods(false).map(&:to_s).sort] }
File.write(ARGV.fetch(0), JSON.pretty_generate(out))
puts "wrote #{ARGV[0]}: #{out.except(:errors, :method_name, :custom_with, :proxy_namespaces, :method_caches, :cache_methods).sum { |_, v| v[:methods].size }} methods"
