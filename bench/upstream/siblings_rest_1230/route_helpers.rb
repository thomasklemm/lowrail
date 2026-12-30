# Named route helpers, url_for and polymorphic helpers across route shapes, arguments, options and defaults.
require "action_controller"
require "active_model"

Rec = Struct.new(:id, :saved) do
  extend ActiveModel::Naming
  def self.name = "Post"
  def to_model = self
  def persisted? = saved != false
  def to_param = id&.to_s
end

SHAPES = {
  plain: ->(m) { m.get "/plain", to: "a#b", as: :x },
  one: ->(m) { m.get "/one/:id", to: "a#b", as: :x },
  two: ->(m) { m.get "/two/:a/:id", to: "a#b", as: :x },
  noformat: ->(m) { m.get "/nf/:id", to: "a#b", as: :x, format: false },
  forced: ->(m) { m.get "/ff/:id", to: "a#b", as: :x, format: true },
  default_format: ->(m) { m.get "/df/:id", to: "a#b", as: :x, format: "json" },
  defaults: ->(m) { m.get "/d/:id", to: "a#b", as: :x, defaults: { format: :xml, kind: "k" } },
  digits: ->(m) { m.get "/r/:id", to: "a#b", as: :x, constraints: { id: /\d+/ } },
  format_req: ->(m) { m.get "/fr/:id", to: "a#b", as: :x, constraints: { format: /json|csv/ } },
  subdomain: ->(m) { m.get "/sd/:id", to: "a#b", as: :x, constraints: { subdomain: "api" } },
  optional_first: ->(m) { m.get "(/:locale)/of/:id", to: "a#b", as: :x },
  scoped_locale: ->(m) { m.scope("/:locale") { m.get "/sl/:id", to: "a#b", as: :x } },
  optional_scope: ->(m) { m.scope("(:locale)", locale: /en|de/) { m.get "/os/:id", to: "a#b", as: :x } },
  optional_last: ->(m) { m.get "/ol/:id(/:page)", to: "a#b", as: :x },
  dotted: ->(m) { m.get "/dt/:id.:format", to: "a#b", as: :x },
  glob: ->(m) { m.get "/gl/*id", to: "a#b", as: :x },
  root: ->(m) { m.root to: "a#b", as: :x },
  host_default: ->(m) { m.get "/hd/:id", to: "a#b", as: :x, host: "other.example" },
  slash: ->(m) { m.get "/ts/:id", to: "a#b", as: :x, trailing_slash: true },
  reserved: ->(m) { m.get "/rs/:anchor/:id", to: "a#b", as: :x },
  user: ->(m) { m.get "/us/:user/:id", to: "a#b", as: :x },
  redirect: ->(m) { m.get "/rd/:id", to: m.redirect("/"), as: :x }
}
ARGS = [[], [1], ["a b/c"], ["é"], [Rec.new(5)], [nil], [""], [1, 2], ["en", 7], [1, 2, 3], [:sym], [false], [["a", "b"]]]
OPTIONS = [
  nil, {}, { format: :json }, { format: "" }, { format: nil }, { format: false }, { "format" => "json" }, { page: 2 }, { "page" => 2 }, { id: 9 },
  { "id" => 9 }, { anchor: "top" }, { anchor: Rec.new(3) }, { host: "h.example" }, { host: "h.example:8080" }, { port: 81 }, { protocol: "https" }, { only_path: true },
  { only_path: false }, { trailing_slash: true }, { trailing_slash: true, format: :json }, { params: { q: 1 } },
  { params: { q: 1 }, z: 2 }, { script_name: "/app" }, { user: "u" }, { user: "u", password: "p" }, { password: "p" }, { locale: "de" },
  { locale: nil }, { locale: "fr" }, { subdomain: "www" }, { subdomain: false }, { domain: "d.example" }, { controller: "c" }, { action: "d" }, { kind: "z" },
  { q: [1, 2], h: { a: nil } }, { q: nil }, { path_params: { locale: "de" } }, { path_params: { id: 4, foo: 1 } }, { anchor: "a b", q: 1, format: :csv },
  ActiveSupport::HashWithIndifferentAccess.new(format: "json", q: 1), { tld_length: 2, subdomain: "x" }
]
CONTROLLER_DEFAULTS = [{}, { locale: "en" }, { host: "ctl.example" }, { trailing_slash: true }, { format: "json" }, { foo: "bar" }, { script_name: "/ctl" }, { params: { t: 1 } }]
SET_DEFAULTS = [{}, { host: "set.example" }, { host: "set.example", protocol: "https" }, { locale: "en" }, { trailing_slash: true }, { host: "set.example", port: 3000 }, { params: { s: 1 } }, { script_name: "/set" }]
RECALL = ENV.key?("RECALL") ? { controller: "a", action: "b", locale: "de", id: "77" } : { controller: "a", action: "b" }

def show(value) = value.is_a?(Exception) ? "#{value.class}: #{value.message[0, 160].gsub(/#<(\w+)[^>]*>/, '#<\1>')}" : value.inspect
def try
  show(yield)
rescue StandardError => e
  show(e)
end

SHAPES.each do |shape, draw|
  SET_DEFAULTS.each do |set_defaults|
    routes = ActionDispatch::Routing::RouteSet.new
    routes.default_url_options = set_defaults
    routes.draw { draw.call(self) }
    CONTROLLER_DEFAULTS.each do |defaults|
      next if set_defaults.any? && defaults.any?
      klass = Class.new(ActionController::Base) do
        def self.name = "AController"
        include routes.url_helpers
        define_method(:default_url_options) { defaults } unless defaults.empty?
      end
      controller = klass.new
      env = Rack::MockRequest.env_for("http://req.example/")
      request = ActionDispatch::Request.new(env)
      request.path_parameters = RECALL.dup
      request.routes = routes if request.respond_to?(:routes=)
      controller.set_request!(request)
      controller.set_response!(ActionDispatch::Response.new)
      ARGS.each do |args|
        OPTIONS.each do |options|
          call = options ? args + [options.dup] : args
          %i[x_path x_url].each do |helper|
            puts "#{shape} set=#{set_defaults} ctl=#{defaults} #{helper}(#{args.map { show(_1) }.join(", ")} | #{options.inspect}) => #{try { controller.public_send(helper, *call) }}"
          end
        end
      end
    end
  end
end
