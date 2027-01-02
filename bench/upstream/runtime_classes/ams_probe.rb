# frozen_string_literal: true

# Differential probe for active_model_serializers' scope_name change: prints one line per case, to diff between two
# checkouts.   ruby ams_probe.rb CHECKOUT
$LOAD_PATH.unshift File.join(File.expand_path(ARGV.fetch(0)), "lib")
require "active_support/all"
require "rails"
require "action_controller"
require "active_model_serializers"
at_exit { warn "lib: #{$LOADED_FEATURES.grep(%r{active_model/serializer\.rb}).join(" ")}  BUNDLE_GEMFILE=#{ENV["BUNDLE_GEMFILE"]}" }

class Model < ActiveModelSerializers::Model
  attributes :id, :title, :current_user, :method
end

BASE = Class.new(ActiveModel::Serializer) { attributes :id, :title }
def serializer(parent = BASE, &body) = Class.new(parent, &body)

CLASSES = {
  "plain" => serializer,
  "uses scope" => serializer { attribute(:who) { current_user } },
  "scope attribute" => serializer { attributes :current_user },
  "public method" => serializer { def current_user = "own" },
  "private method" => serializer { attribute(:who) { current_user }; private def current_user = "private" },
  "protected method" => serializer { attribute(:who) { current_user }; protected def current_user = "protected" },
  "method_missing" => serializer { attribute(:who) { current_user }; def method_missing(name, *args) = "mm #{name}" },
  "method_missing and respond_to_missing?" => serializer do
    attribute(:who) { current_user }
    def method_missing(name, *args) = "mm #{name}"
    def respond_to_missing?(name, all = false) = name == :current_user || super
  end,
  "method_missing calls super" => serializer { attribute(:who) { current_user }; def method_missing(name, *args) = super },
  "included method_missing" => serializer do
    attribute(:who) { current_user }
    include(Module.new { def method_missing(name, *args) = "module #{name}" })
  end,
  "respond_to_missing? only" => serializer { attribute(:who) { current_user }; def respond_to_missing?(name, all = false) = false },
  "attribute named method" => serializer { attributes :method; def method = "m" },
  "condition" => serializer { attribute(:secret, if: :current_user) { "s" } },
  "unless condition" => serializer { attribute(:secret, unless: :current_user) { "s" } },
  "super" => serializer { attribute(:who) { current_user }; def current_user = super },
  "no super in initialize" => serializer { def initialize(object, options = {}) = self.object = object },
  "defined?" => serializer { attribute(:who) { defined?(current_user) } },
  "with arguments" => serializer { attribute(:who) { current_user(1) } },
}.freeze
OPTIONS = {
  "none" => {},
  "scope only" => { scope: "S" },
  "symbol" => { scope: "S", scope_name: :current_user },
  "nil scope" => { scope: nil, scope_name: :current_user },
  "string" => { scope: "S", scope_name: "current_user" },
  "other name" => { scope: "S", scope_name: :view_context },
  "kernel name" => { scope: "S", scope_name: :format },
  "attribute name" => { scope: "S", scope_name: :title },
}.freeze

def try
  yield.inspect
rescue NameError, ArgumentError, SystemStackError => e
  "#{e.class.name}: #{e.message[/\A.*?(?= for |$)/]}"
end

model = Model.new(id: 1, title: "t", current_user: "object user", method: "object method")
# Twice, so an instance built with a scope name would show in a later one without it.
2.times do |round|
  CLASSES.each do |class_name, klass|
    OPTIONS.each do |option_name, options|
      row = [round, class_name, option_name]
      instance = klass.new(model, options.dup)
      row << try { instance.serializable_hash }
      name = options[:scope_name] || :current_user
      row << try { instance.respond_to?(name) } << try { instance.respond_to?(name, true) }
      row << try { instance.public_send(name) } << try { instance.instance_eval(name.to_s) }
      row << try { instance.respond_to?(:unknown_name) } << try { instance.unknown_name }
      row << try { instance.method(name).call }
      row << try { instance.public_send("#{name}=", 1) }
      row << try { instance.freeze.public_send(name) }
      puts row.join(" | ")
    end
  end
end
