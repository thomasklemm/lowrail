# Polymorphic helpers, resolve, direct, mounted engines and helpers whose names collide.
require "rails"
require "rails/engine"
require "active_model"
require "action_controller"
require "action_view"
module Adm; def self.use_relative_model_naming? = true; end
class M; include ActiveModel::Model; attr_accessor :id, :p; def persisted? = p; def to_param = persisted? ? id.to_s : nil; def self.r(id = 1) = new(id: id, p: true); end
class Post < M; end
class Comment < M; end
class Sheep < M; end
class Basket < M; end
class Profile < M; end
class News < M; def self.model_name = ActiveModel::Name.new(self, nil, "News"); end
class Slug < M; def to_param = "a b/ü"; end
class NilParam < M; def self.model_name = ActiveModel::Name.new(self, nil, "Post"); def to_param = nil; end
class Adm::Post < M; end
class Deco; def initialize(m) = @m = m; def to_model = @m; end
class Eng < Rails::Engine; isolate_namespace(Module.new { def self.name = "EngNs"; def self.to_s = "EngNs" }) rescue nil; end
Eng.routes.draw { resources :posts; get "x", to: "c#x", as: :x; root "c#r" }
SET = ActionDispatch::Routing::RouteSet.new
SET.draw do
  resources(:posts) { resources :comments; get :pre, on: :member; get :col, on: :collection }
  resources :sheep, :news, :slugs
  resource :basket
  resource :profile
  resolve("Basket") { |b, o| [:basket, o] }
  resolve("Profile") { |pr, opts| route_for(:profile, opts) }
  direct(:home) { "https://home.example" }
  direct(:cdn, host: "cdn.example", d: 1) { |m, o| "https://#{o[:host]}/#{m}?#{o.except(:host).to_query}" }
  direct(:main) { |m, o| [m, o] }
  direct(:arr) { [:posts, { anchor: "z" }] }
  direct(:hashy) { { controller: "posts", action: "index" } }
  direct(:ctx) { |o| "/#{o.inspect.delete(" ")}" }
  namespace(:admin) { resources :posts; resources :comments }
  namespace(:adm) { resources :posts }
  scope("(:locale)") { resources :pages }
  scope(":tenant") { resources :orders }
  get "both", to: "c#b", as: :both


  get "a/*rest", to: "c#g", as: :glob
  get "f/:id.:format", to: "c#f", as: :fmt
  mount Eng, at: "/eng", as: :eng
  mount Eng => "/t/:tid/eng", as: :teng
  root "c#root"
end
HOST = Class.new { include SET.url_helpers; include SET.mounted_helpers; def default_url_options = { host: "h.example" } }
CTRL = Class.new(ActionController::Base) { include SET.url_helpers; include SET.mounted_helpers; def self.name = "C" }
def ctrl(script: "", path: "/", params: {})
  c = CTRL.new; r = ActionDispatch::Request.new(Rack::MockRequest.env_for("http://c.example#{path}", "SCRIPT_NAME" => script)); r.path_parameters = params; r.routes = SET; c.set_request!(r); c
end
def show(name)
  v = begin; yield.inspect.gsub(/0x\h+/, "0x"); rescue Exception => e; "#{e.class}: #{e.message.lines.first.to_s.chomp.gsub(/0x\h+/, "0x")[0, 170]}"; end
  puts "#{name} => #{v}"
end
P, C = Post.r(1), Comment.r(2)
OBJ = { post: P, new_post: Post.new, klass: Post, comment_nested: [P, C], new_nested: [P, Comment.new], klass_nested: [P, Comment], admin: [:admin, P], admin_new: [:admin, Post.new], admin_nested: [:admin, P, C], sheep: Sheep.r, sheep_new: Sheep.new, sheep_class: Sheep, news: News.r, news_class: News, slug: Slug.r, nilparam: NilParam.r, basket: Basket.r, basket_new: Basket.new, basket_arr: [Basket.r], profile: Profile.r, profile_arr: [:admin, Profile.r], adm: Adm::Post.r, deco: Deco.new(P), deco_new: Deco.new(Post.new), deco_arr: [Deco.new(P), Deco.new(C)], sym: :posts, sym_arr: [:posts], sym2: [:admin, :posts], str: "posts", str_url: "http://x", str_arr: ["admin", P], nil: nil, nil_arr: [nil, P], empty: [], hash: { controller: "posts", action: "index" }, hash_id: { id: P }, arr_nil_only: [nil], one: [P], unknown: Object.new, undefd: Class.new(M) { def self.name = "Zork" }.r, eng: [:eng, P], arr_opts: [P, { a: 1 }], frozen: [:admin, P].freeze, int: 1, action_arr: [:pre, P], edit_arr: [:edit, :admin, P], main_direct: [:main, P] }
OPTS = { none: {}, action: { action: :edit }, action_str: { action: "pre" }, new: { action: "new" }, format: { format: :json }, anchor: { anchor: "x" }, host: { host: "o.example" }, path: { routing_type: :path }, url: { routing_type: :url }, only: { only_path: true }, script: { script_name: "/s" }, q: { q: 1, r: [1, 2] }, trailing: { trailing_slash: true }, params: { params: { a: 1 } }, nilv: { a: nil } }
hosts = { host: -> { HOST.new }, ctrl: -> { ctrl }, sub: -> { ctrl(script: "/sub", path: "/posts/5", params: { controller: "posts", action: "show", id: "5" }) } }
hosts.each do |hn, h|
  OBJ.each do |on, o|
    OPTS.each { |pn, op| %i[polymorphic_url polymorphic_path].each { |m| show("#{hn} #{m} #{on} #{pn}") { h.call.send(m, o, op) } } }
    show("#{hn} url_for #{on}") { h.call.url_for(o) }
    show("#{hn} edit #{on}") { h.call.edit_polymorphic_path(o) }
    show("#{hn} new #{on}") { h.call.new_polymorphic_url(o, a: 1) }
    show("#{hn} mutated #{on}") { a = o.dup; h.call.polymorphic_path(a); a.is_a?(Array) ? a.size : 0 }
    show("#{hn} full_url_for #{on}") { h.call.full_url_for(o) }
  end
  %w[home cdn main arr hashy ctx both both_path both_url eng teng glob fmt root pages page order orders posts col_posts].product(%w[path url], [[], [1], [P], [1, 2], [{}], [{ a: 1 }], [1, { a: 1 }], [{ locale: "de", tenant: "t" }], [1, { "a" => 2 }], [nil]]).each { |n, s, a| show("#{hn} #{n}_#{s} #{a.map(&:class)} #{a.grep(Hash)}") { h.call.send("#{n}_#{s}", *a.map(&:dup)) } }
  show("#{hn} eng proxy") { h.call.eng.posts_path }
  show("#{hn} eng proxy record") { h.call.eng.post_url(P, a: 1) }
  show("#{hn} eng proxy polymorphic") { h.call.eng.polymorphic_path(P) }
  show("#{hn} eng url_for") { h.call.url_for([h.call.eng, P]) }
  show("#{hn} eng polymorphic arr") { h.call.polymorphic_path([h.call.eng, P], action: :edit) }
  show("#{hn} teng") { h.call.teng.posts_path(tid: 4) }
  show("#{hn} main_app") { h.call.main_app.posts_path }
  show("#{hn} eng direct") { h.call.eng.ed_path }
  show("#{hn} respond") { %i[both_path both_path_path both_url_path eng_path home_path post_path nope_path].map { |m| h.call.respond_to?(m) } }
end
show("names") { SET.named_routes.names.sort }
show("both routes") { [HOST.new.both_path, HOST.new.both_path_path, HOST.new.both_url, HOST.new.both_url_url] }
show("url_helpers module") { [SET.url_helpers.posts_path, SET.url_helpers.polymorphic_path(P), SET.url_helpers.url_for(controller: "posts", action: "index", only_path: true)] }
show("redraw") { SET.draw { get "n", to: "c#n", as: :fresh }; [HOST.new.respond_to?(:posts_path), HOST.new.fresh_path] }
show("append clash") { s = ActionDispatch::Routing::RouteSet.new; s.draw { get "a", to: "c#a", as: :x; get "b", to: "c#b", as: :x } }
[%w[both both_path], %w[both both_url], %w[x edit_x], %w[post posts], %w[new_post post]].each { |a, b| show("collision #{a} #{b}") { s = ActionDispatch::Routing::RouteSet.new; s.draw { get "a", to: "c#a", as: a; get "b/:id", to: "c#b", as: b }; h = Class.new { include s.url_helpers; def default_url_options = { host: "h" } }.new; [a, b].flat_map { |n| [(h.send("#{n}_path") rescue $!.class), (h.send("#{n}_path", 3) rescue $!.class), (h.send("#{n}_url") rescue $!.class)] } } }
