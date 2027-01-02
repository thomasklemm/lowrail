# Further cases beside ams_probe.rb: methods and modules added after a serializer was built. ruby ams_edge_probe.rb CHECKOUT
$LOAD_PATH.unshift File.join(File.expand_path(ARGV.fetch(0)), "lib")
require "active_support/all"; require "rails"; require "action_controller"; require "active_model_serializers"
at_exit { warn "lib: #{$LOADED_FEATURES.grep(%r{active_model/serializer\.rb}).join(" ")}  BUNDLE_GEMFILE=#{ENV["BUNDLE_GEMFILE"]}" }
class Resource < ActiveModelSerializers::Model; attributes :current_user; end
module Forward; def current_user = object.current_user; end
class Secret < ActiveModel::Serializer; attribute(:secret, if: :current_user) { :hidden }; end
M = Resource.new(current_user: :owner); O = { scope: nil, scope_name: :current_user }.freeze
def show(k) = puts("#{k}: #{(yield).inspect}") rescue puts("#{k}: #{$!.class}")
def make(k = Secret) = k.new(M, O.dup)
show("extend") { make.extend(Forward).serializable_hash }
show("extend twice") { make.extend(Module.new).extend(Forward).serializable_hash }
show("extend in initialize") { Class.new(Secret) { def initialize(*) = (super; extend Forward) }.then { make(_1).serializable_hash } }
show("extend before super") { Class.new(Secret) { def initialize(*) = (extend Forward; super) }.then { make(_1).serializable_hash } }
show("own singleton then extend") { s = make; def s.current_user = :mine; s.extend(Forward); [s.current_user, s.serializable_hash] }
show("extend then own singleton") { s = make.extend(Forward); def s.current_user = :mine; s.current_user }
show("singleton include") { s = make; s.singleton_class.include(Forward); s.serializable_hash }
show("singleton prepend") { s = make; s.singleton_class.prepend(Forward); s.serializable_hash }
show("class << include") { s = make; class << s; include Forward; end; s.serializable_hash }
show("Kernel extend") { s = make; Kernel.instance_method(:extend).bind(s).call(Forward); s.serializable_hash }
show("own extend without super") { k = Class.new(Secret) { def extend(*m) = Kernel.instance_method(:extend).bind(self).call(*m) }; make(k).extend(Forward).serializable_hash }
show("class reopened after") { k = Class.new(Secret); s = make(k); k.class_eval { def current_user = :late }; [s.serializable_hash, make(k).serializable_hash] }
show("module included in class after") { k = Class.new(Secret); s = make(k); k.include(Forward); s.serializable_hash }
show("module mm extended") { s = make; s.extend(Module.new { def method_missing(n, *) = :mm; def respond_to_missing?(*) = true }); [s.current_user, s.serializable_hash] }
show("args") { make.current_user(1) }
show("arity") { make.method(:current_user).arity }
show("dup") { make.dup.respond_to?(:current_user) }
show("clone") { make.clone.respond_to?(:current_user) }
show("frozen") { make.freeze.current_user }
show("scope later") { s = make; s.scope = 5; [s.current_user, s.public_send(:current_user), s.instance_eval { defined?(current_user) }] }
show("parent mm") { k = Class.new(Secret) { def method_missing(n, *) = :mm; def respond_to_missing?(*) = true }; c = Class.new(k); make(k); [make(c).current_user, make(c).serializable_hash] }
show("parent first then child mm") { k = Class.new(Secret); make(k); c = Class.new(k) { def method_missing(n, *) = :mm; def respond_to_missing?(*) = true }; [make(c).current_user, make(c).serializable_hash] }
show("without scope_name") { [Secret.new(M, scope: 1).respond_to?(:current_user), (Secret.new(M, scope: 1).serializable_hash)] }
show("two names") { a = make; b = Secret.new(M, scope: 2, scope_name: :view_context); [a.respond_to?(:view_context), b.respond_to?(:current_user), b.view_context] }
show("attribute reads model") { Class.new(ActiveModel::Serializer) { attributes :current_user }.then { |k| [k.new(M, O.dup).serializable_hash, k.new(M, {}).serializable_hash] } }
%i[initialize instance_options format extend object= method_missing respond_to_missing?].each { |n| show("name #{n}") { Class.new(ActiveModel::Serializer).new(M, scope: :live, scope_name: n).public_send(n) } }
show("ancestors") { k = Class.new(Secret); make(k); k.ancestors.first == k }
show("instance variables") { make.instance_variables }
