# alias_method around method_missing, on a class (or the child of one) already built with a scope_name
require 'logger'; require 'active_support/all'; require 'active_model_serializers'
puts "#{RUBY_VERSION} lib: #{$LOADED_FEATURES.grep(%r{active_model/serializer\.rb}).join(' ')}"
class Post < ActiveModelSerializers::Model; attributes :id, :title; end
POST = Post.new(id: 1, title: 'Hello'); WITH = { scope: :bob, scope_name: :current_user }
def show(k) puts "#{k}: #{yield.inspect}"; rescue Exception => e; puts "#{k}: #{e.class}"; end
class ApplicationSerializer < ActiveModel::Serializer
  def method_missing(name, *args) object.respond_to?(name) ? object.public_send(name, *args) : super end
  def respond_to_missing?(name, all = false) object.respond_to?(name) || super end
end
WRAP = lambda do |_|
  attribute(:shout) { title.upcase }
  alias_method :forward, :method_missing
  def method_missing(name, *args) name == :extra ? 1 : forward(name, *args) end
end
early = Class.new(ApplicationSerializer, &WRAP)
show('child loaded before the parent is used') { early.new(POST, WITH).serializable_hash }
ApplicationSerializer.new(POST, WITH)
late = Class.new(ApplicationSerializer, &WRAP)
show('child loaded after, scope_name') { late.new(POST, WITH).serializable_hash }
show('child loaded after, no scope_name, built first') { Class.new(ApplicationSerializer, &WRAP).new(POST, {}).serializable_hash }
show('child loaded after, no scope_name') { late.new(POST, {}).serializable_hash }
ApplicationSerializer.class_exec(ApplicationSerializer, &WRAP)
show('same class patched after use') { ApplicationSerializer.new(POST, WITH).serializable_hash }
# the same for a hook that only reports unknown names
plain = Class.new(ActiveModel::Serializer) { attribute(:n) { nope rescue 'rescued' } }; plain.new(POST, WITH)
child = Class.new(plain) { alias_method :old, :method_missing; def method_missing(name, *args) old(name, *args) end }
show('unknown name, rescued') { child.new(POST, WITH).serializable_hash }
