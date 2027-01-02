# ruby ams_dispatch_probe.rb CHECKOUT: code that changes method lookup before or while a serializer is built
$LOAD_PATH.unshift File.join(File.expand_path(ARGV.fetch(0)), "lib")
require "active_support/all"; require "active_model_serializers"
at_exit { warn "lib: #{$LOADED_FEATURES.grep(%r{active_model/serializer\.rb}).join(" ")}  BUNDLE_GEMFILE=#{ENV["BUNDLE_GEMFILE"]}" }
Forwarding = Module.new { private; def method_missing(name, *args, &block) = object.respond_to?(name) ? object.public_send(name, *args, &block) : super }
NotMissing = Module.new { def respond_to_missing?(*) = false }
POST = Class.new(ActiveModelSerializers::Model) { attributes :current_user }.new(current_user: :author)
def show(name, body, count = 2)
  k = Class.new(ActiveModel::Serializer) { attribute(:notes, if: :current_user) { "notes" } }
  k.class_eval(&body)
  puts "#{name}: " + Array.new(count) { (k.new(POST, scope: nil, scope_name: :current_user).serializable_hash rescue $!.class).inspect }.join(" ")
end
show "extend before super", -> (_) { def initialize(*) = (extend(Forwarding); super) }
show "extend after super", -> (_) { def initialize(*) = (super; extend(Forwarding)) }
show "extend before super, respond_to_missing? only", -> (_) { def initialize(*) = (extend(NotMissing); super) }
show "singleton method_missing before super", -> (_) { def initialize(*) = (define_singleton_method(:method_missing) { |n, *| object.public_send(n) }; super) }
show "unary respond_to?", -> (_) { def respond_to?(name) = super }
show "respond_to? hides a method", -> (_) { def current_user = :own; def respond_to?(n, all = false) = n != :current_user && super }
show "included module", -> (_) { include Forwarding }
show "prepended module", -> (_) { prepend Forwarding }
show "own extend with keyword", -> (_) { def initialize(*) = (super; extend(Module.new, key: 1)); def extend(*mods, key:) = super(*mods) }
show "attribute named method", -> (_) { attributes :method; def method = "post" }
