# frozen_string_literal: true

# RF1 differential probe: LookupContext#formats= and whole requests, run once per Rails tree; compare the outputs.
#   BUNDLE_GEMFILE=GEMFILE_FOR_TREE ruby probe.rb OUT.json
require "bundler/setup"
require "action_controller/railtie"
require "action_view/railtie"
require "json"

class ProbeApp < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "x" * 64
  config.hosts.clear
  routes.append do
    get "/json" => "probe_api#show"
    get "/html" => "probe_html#show"
    get "/either" => "probe_html#either"
  end
end
ProbeApp.initialize!

class ProbeApiController < ActionController::API
  def show = render(json: { ok: true, formats: formats })
end

class ProbeHtmlController < ActionController::Base
  def show = render(inline: "<p><%= formats.inspect %></p>")

  def either
    respond_to do |format|
      format.html { render inline: "html <%= formats.first(3).inspect %>" }
      format.json { render json: { formats: formats.first(3) } }
      format.any { render plain: "any #{formats.first(3).inspect}" }
    end
  end
end

def show(value)
  case value
  when Mime::Type then "Mime[#{value}]"
  else value.inspect
  end
end

# Exactness checklist 2/4/7: an Array subclass that records the calls made on it, frozen inputs.
class TracingArray < Array
  attr_reader :log
  def initialize(*) = (super; @log = [])
  %i[dup delete uniq! concat each].each do |m|
    define_method(m) { |*a, &b| (@log ||= []) << m; super(*a, &b) }
  end
end

def assign(values)
  lc = ActionView::LookupContext.new([])
  lc.formats = values
  { formats: lc.formats.map { show(_1) }, html_fallback: lc.instance_variable_get(:@html_fallback_for_js),
    input_after: values.respond_to?(:map) ? values.map { show(_1) } : show(values) }
rescue => e
  { error: e.class.name, message: e.message }
end

INPUTS = [
  ["*/*"], [Mime::ALL], [:js, Mime::ALL], ["*/*", :js], [:js, "*/*"], [:html], [:json], [:js], [], nil,
  [:invalid], [:invalid, "*/*"], ["*/*", :invalid, :invalid], [:invalid, "*/*", :html, :invalid], ["*/*", "*/*"],
  [:html, :html, "*/*"], ["also bad", "*/*"], [nil, "*/*"], [nil], ["*/*", nil, :html],
  ["text/html", "*/*"], [:json, :html, "*/*", :xml], [Mime[:json], "*/*"],
].freeze

results = {}
run_inputs = ->(tag) do
  INPUTS.each_with_index do |input, i|
    results["#{tag} #{i} #{input.inspect}"] = assign(input&.dup)
    results["#{tag} frozen #{i}"] = assign(input.dup.freeze) if input
  end
  t = TracingArray.new(["*/*", :html])
  results["#{tag} tracing"] = assign(t).merge(calls: t.log)
end

run_inputs.("boot")

app = Rails.application
ACCEPTS = ["*/*", "application/json", "application/json, */*", "text/html", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
  "application/x-unknown", "application/x-unknown, */*", "text/plain, */*;q=0.1", "", nil, "image/webp,*/*", "application/xml;q=0.5, application/json"]
request = ->(tag, path, accept) do
  env = Rack::MockRequest.env_for("http://localhost#{path}", "REMOTE_ADDR" => "127.0.0.1")
  env["HTTP_ACCEPT"] = accept if accept
  status, headers, body = app.call(env)
  text = +""
  body.each { text << _1 }
  body.close if body.respond_to?(:close)
  results["#{tag} #{path} #{accept.inspect}"] = { status: status, body: text, content_type: headers["content-type"], vary: headers["vary"] }
rescue => e
  results["#{tag} #{path} #{accept.inspect}"] = { error: e.class.name, message: e.message[0, 200] }
end
requests = ->(tag) do
  %w[/json /html /either /json?format=json /either?format=json /either.json /html.xml /either?format=bogus].each do |path|
    ACCEPTS.each { request.(tag, path, _1) }
  end
end
requests.("boot")

# A Mime type registered after boot (late registration updates default_formats), and one unregistered.
Mime::Type.register "application/x-probe", :probe
run_inputs.("registered")
requests.("registered")
results["registered default_formats include :probe"] = ActionView::Base.default_formats.include?(:probe)
Mime::Type.unregister :probe
run_inputs.("unregistered")
results["unregistered default_formats include :probe"] = ActionView::Base.default_formats.include?(:probe)

# An app that sets default_formats itself: a valid subset, then a symbol that isn't registered.
ActionView::Base.default_formats = [:html, :json]
run_inputs.("custom default_formats")
requests.("custom default_formats")
ActionView::Base.default_formats = [:html, :not_registered]
run_inputs.("invalid default_formats")
requests.("invalid default_formats")

File.write(ARGV.fetch(0), JSON.pretty_generate(rails: Rails.gem_version.to_s, tree: Gem.loaded_specs["actionview"].full_gem_path,
  results: results) + "\n")
puts "#{results.size} results"
