# Methods whose signature or body changed: HashWithIndifferentAccess and the route mapper.
require "action_controller"
require "action_dispatch"
require "active_support/core_ext/hash/indifferent_access"
def show(name)
  value = begin
    v = yield
    v.is_a?(Hash) ? "#{v.class} #{v.inspect} default=#{v.default.inspect}" : v.inspect
  rescue Exception => e
    "#{e.class}: #{e.message.lines.first&.chomp&.[](0, 160)}"
  end
  puts "#{name} => #{value}"
end
W = ActiveSupport::HashWithIndifferentAccess
class Sub < W; def fetch(*a) = super(*a); end
class HashLike; def to_hash = { x: 1, "y" => { z: 2 } }; end
hashes = { plain: { a: 1, "b" => { c: [{ d: 1 }] }, 3 => nil, nil => 4 }, empty: {}, default: Hash.new(7).merge!(a: 1), proc: Hash.new { |h, k| "p#{k.inspect}" }.merge!(a: 1), identity: {}.compare_by_identity.merge!("a" => 1), like: HashLike.new, params: ActionController::Parameters.new(a: 1), array: [[:a, 1]], nil: nil }
hashes.each do |n, h|
  [W, Sub].each do |k|
    show("#{k} new #{n}") { k.new(h) }
    show("#{k} new block #{n}") { k.new { |hh, kk| "b#{kk.inspect}" }.update(h)[:zz] }
    wi = (k.new(h.respond_to?(:to_hash) ? h : {}) rescue next)
    [:a, "a", :b, 3, nil, :zz, "zz", 1.5].each do |key|
      show("#{k} #{n} fetch #{key.inspect}") { wi.fetch(key) }
      show("#{k} #{n} fetch #{key.inspect} nil") { wi.fetch(key, nil) }
      show("#{k} #{n} fetch #{key.inspect} false") { wi.fetch(key, false) }
      show("#{k} #{n} fetch #{key.inspect} hash") { wi.fetch(key, a: 1) }
      show("#{k} #{n} fetch #{key.inspect} block") { wi.fetch(key) { |x| [x] } }
      show("#{k} #{n} fetch #{key.inspect} both") { wi.fetch(key, 1) { |x| [x] } }
      show("#{k} #{n} fetch #{key.inspect} &sym") { wi.fetch(key, &:to_s) }
      show("#{k} #{n} dig #{key.inspect}") { wi.dig(key) }
      show("#{k} #{n} [] #{key.inspect}") { wi[key] }
    end
    show("#{k} #{n} fetch none") { wi.fetch }
    show("#{k} #{n} fetch three") { wi.fetch(1, 2, 3) }
    hashes.each do |m, o|
      show("#{k} #{n} merge #{m}") { wi.merge(o) }
      show("#{k} #{n} merge two #{m}") { wi.merge(o, { a: 9, q: 1 }) }
      show("#{k} #{n} merge block #{m}") { wi.merge(o) { |key, x, y| [key, x, y] } }
      show("#{k} #{n} merge &proc #{m}") { wi.merge(o, { a: 5 }, &->(key, x, y) { [key, x, y] }) }
      show("#{k} #{n} reverse_merge #{m}") { wi.reverse_merge(o) }
      show("#{k} #{n} replace #{m}") { wi.dup.replace(o) }
    end
    show("#{k} #{n} merge none") { wi.merge }
    show("#{k} #{n} merge kw") { wi.merge(a: 2, b: 3) }
    [{ a: :x }, { "a" => "x" }, { a: "b" }, { b: :a, a: :b }, { zz: 1 }, {}, { a: nil }, { 3 => :four }].each do |map|
      show("#{k} #{n} transform_keys #{map}") { wi.transform_keys(map) }
      show("#{k} #{n} transform_keys block #{map}") { wi.transform_keys(map) { |x| "#{x}!" } }
      show("#{k} #{n} transform_keys! #{map}") { wi.dup.transform_keys!(map) }
    end
    show("#{k} #{n} to_hash") { wi.to_hash }
  end
end
rack = ->(env) { [200, {}, [""]] }
require "rails"
require "rails/engine"
class Eng < Rails::Engine; end
def routes(name, &block)
  show(name) do
    set = ActionDispatch::Routing::RouteSet.new
    set.draw(&block)
    set.routes.map { |r| [r.name, r.verb, r.path.spec.to_s, r.defaults, r.requirements.transform_values(&:to_s), r.path.anchored, r.app.class.name] }
  end
end
opts = { none: {}, as: { as: :foo }, as_nil: { as: nil }, as_str: { as: "foo" }, path: { path: "p" }, path_nil: { path: nil }, path_empty: { path: "" }, path_slash: { path: "/" }, module: { module: "m" }, module_nil: { module: nil }, module_false: { module: false }, constraints: { constraints: { id: /\d/ } }, constraints_lambda: { constraints: ->(r) { true } }, defaults: { defaults: { format: :json } }, format: { format: false }, only: { only: :show }, except: { except: :index }, shallow: { shallow: true }, shallow_path: { shallow: true, shallow_path: "s", shallow_prefix: "sp" }, param: { param: :slug }, id_kw: { id: /x/ }, controller: { controller: "c" }, action: { action: "a" }, via: { via: [:get, :post] }, to: { to: "c#a" }, on: { on: :member }, anchor: { anchor: false }, custom: { foo: "bar" }, path_names: { path_names: { new: "neu" } }, internal: { internal: true } }
verbs = %i[get post put patch delete options match root]
opts.each do |n, o|
  routes("namespace #{n}") { namespace(:admin, **o) { get "x"; resources :posts; resource :me; get "y", to: "c#y" } }
  routes("namespace str #{n}") { namespace("admin/deep", **o) { resources(:posts) { resources :comments } } }
  routes("scope #{n}") { scope(**o) { get "x", to: "c#x"; resources :posts } }
  routes("scope path #{n}") { scope("/s", **o) { get "x", to: "c#x"; resources(:posts) { resources :comments } } }
  routes("scope sym #{n}") { scope(:s, ":t", **o) { get "x", to: "c#x" } }
  routes("resources #{n}") { resources(:posts, **o) { member { get :m }; collection { get :c }; get :plain; resources :comments } }
  routes("resources two #{n}") { resources :posts, :tags, **o }
  routes("resource #{n}") { resource(:post, **o) { get :m; resources :comments } }
  routes("mount #{n}") { mount Eng, at: "/e", **o }
  routes("mount hash #{n}") { mount({ Eng => "/e" }.merge(o)) }
  routes("mount arrow #{n}") { mount Eng => "/e", **o }
  routes("mount no at #{n}") { mount Eng, **o }
  routes("mount scope #{n}") { scope("/in", as: "in") { mount rack, at: "/e", **o } }
  verbs.each { |v| routes("#{v} #{n}") { v == :root ? root("c#i", **o) : send(v, "/z/:id", **o) } }
  verbs.first(7).each { |v| routes("#{v} arrow #{n}") { send(v, "/z/:id" => "c#a", **o) } }
  routes("get sym #{n}") { get :about, **{ to: "c#a" }.merge(o) }
  routes("get many #{n}") { controller(:c) { get "a", "b", **o } }
  routes("concern #{n}") { concern(:cm) { |x| resources :comments, **x }; resources :posts, concerns: :cm; concerns :cm, **o }
  routes("direct #{n}") { direct(:hp, **o) { "http://x" } }
end
routes("devise-like") { scope(as: "user", path: "users", module: "devise") { resource :session, only: [], path: "", controller: "sessions" do get :new, path: "login", as: "new"; match :destroy, path: "logout", as: "destroy", via: [:delete] end } }
