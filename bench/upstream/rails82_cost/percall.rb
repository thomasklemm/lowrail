# frozen_string_literal: true

# Per-call cases on one Rails checkout: exact instructions, objects, SQL and a digest of the result.
#   percall.sh RAILS_TREE OUT.json [interp|yjit]   (ONLY=regexp, DB=postgresql, DEFAULTS=8.1, PART=1/4, LOG_LEVEL=info, SQL_ONLY=1: natively, SQL and objects only)
# A one-file production app with the same load_defaults on every tree. Instructions come from the census sampler
# under the patched Valgrind (counted; its samples are not used), with GC off in the window.
require "bundler/setup"
TREE = ENV.fetch("RAILS_TREE")
COMPONENTS = %w[activesupport activemodel activerecord activejob actionview actionpack actionmailer railties].freeze
COMPONENTS.reverse_each { $LOAD_PATH.unshift("#{TREE}/#{_1}/lib") }
ENV["RAILS_ENV"] = "production"
ENV["SECRET_KEY_BASE"] = "census" * 16
require "rails"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "action_mailer/railtie"
require "active_job/railtie"
require "json"
require "digest"
require "tmpdir"
# Also at the end: run from a Rails checkout, an app without config.ru puts that checkout's lib on the load path.
check_tree = lambda do
  stray = $LOADED_FEATURES.grep(%r{/(#{COMPONENTS.join("|")})(-[\d.]+)?/lib/}).reject { _1.start_with?(TREE) }
  abort "Rails loaded from elsewhere: #{stray.first(3)}" if stray.any?
end
check_tree.call

ROOT = Dir.mktmpdir("percall")
at_exit { FileUtils.rm_rf(ROOT) }
FileUtils.mkdir_p(%w[app/views/posts app/views/layouts app/views/post_mailer config log].map { "#{ROOT}/#{_1}" })
{
  "layouts/application.html.erb" => "<html><head><title><%= content_for(:title) || 'x' %></title><%= csrf_meta_tags %></head><body><%= yield %></body></html>",
  "posts/index.html.erb" => "<% content_for :title, 'Posts' %><ul><%= render partial: 'posts/post', collection: @posts, as: :post %></ul><%= link_to 'New', new_post_path %>",
  "posts/_post.html.erb" => "<li id=\"<%= dom_id(post) %>\"><%= link_to post.title, post_path(post) %> <%= post.author.name %> <%= time_tag post.created_at %></li>",
  "posts/edit.html.erb" => "<%= form_with model: @post do |f| %><%= f.label :title %><%= f.text_field :title %><%= f.text_area :body %><%= f.check_box :published %><%= f.collection_select :author_id, @authors, :id, :name %><%= f.submit %><% end %><%= button_to 'Delete', post_path(@post), method: :delete %>",
  "post_mailer/created.html.erb" => "<p><%= @post.title %></p><%= link_to 'Show', post_url(@post) %>",
  "post_mailer/created.text.erb" => "<%= @post.title %> <%= post_url(@post) %>",
}.each { |path, body| File.write("#{ROOT}/app/views/#{path}", body) }

class App < Rails::Application
  config.load_defaults ENV.fetch("DEFAULTS", "8.1")
  config.root = ROOT
  config.eager_load = true
  config.cache_store = :memory_store
  config.log_level = ENV.fetch("LOG_LEVEL", "fatal").to_sym
  config.logger = Logger.new(ENV["LOG_LEVEL"] ? File::NULL : nil)
  config.hosts.clear
  config.active_job.queue_adapter = :test
  config.action_mailer.delivery_method = :test
  config.action_mailer.default_url_options = { host: "localhost" }
  config.secret_key_base = ENV["SECRET_KEY_BASE"]
  config.active_record.database_selector = nil
  config.yjit = false # load_defaults turns it on, also in the interpreter runs; --yjit decides
end
ENV["DATABASE_URL"] = ENV["DB"] == "postgresql" ? "postgresql:///#{ENV.fetch("PGDATABASE", "percall")}" : "sqlite3::memory:"
Rails.application.initialize!
ActiveRecord::Base.logger = nil unless ENV["LOG_LEVEL"]
ActiveRecord::Base.lease_connection

require_relative "percall_schema"
require_relative "percall_cases"

only = ENV["ONLY"] && Regexp.new(ENV["ONLY"])
cases = Percall::CASES.select { |name, _| only.nil? || only.match?(name) }
if ENV["PART"]
  part, parts = ENV["PART"].split("/").map { Integer(_1) }
  cases = cases.to_a.each_slice((cases.size / parts.to_f).ceil).to_a.fetch(part - 1).to_h
end
abort "no cases" if cases.empty?

def plain(value)
  case value
  when ActiveRecord::Base then [value.class.name, value.attributes.except("updated_at", "created_at").transform_values(&:inspect)]
  when ActiveRecord::Relation, Array then value.map { plain(_1) }
  when Hash then value.to_h { |k, v| [plain(k).inspect, plain(v)] }
  else value.inspect.gsub(/0x\h+/, "0x")
  end
end

jit = RubyVM::YJIT.enabled?
abort "YJIT is #{jit ? "on" : "off"}" unless jit == (ENV["MODE"] == "yjit")
counters = -> { jit ? RubyVM::YJIT.runtime_stats.values_at(:compiled_iseq_count, :compiled_block_count, :invalidation_count) : nil }
require ENV.fetch("CENSUS_CPU_EXT") unless ENV["SQL_ONLY"]
warmup = Integer(ENV.fetch("WARMUP", jit ? "150" : "20"))
calls = Integer(ENV.fetch("CALLS", "10"))

rows = cases.each_with_index.map do |(name, call), index|
  row = { case: name }
  warn "#{index + 1}/#{cases.size} #{name}"
  begin
    2.times { call.call }
    sql = []
    subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") { |*, p| sql << [p[:cached], p[:sql]] unless p[:name] == "SCHEMA" }
    value = plain(call.call)
    ActiveSupport::Notifications.unsubscribe(subscriber)
    row[:sql] = sql.map { |cached, s| cached ? "CACHE #{s}" : s }
    row[:value] = Digest::SHA256.hexdigest(value.inspect)[0, 16]
    row[:sample] = value.inspect[0, 300]
  rescue => e
    ActiveSupport::Notifications.unsubscribe(subscriber) if subscriber
    next row.merge(error: "#{e.class}: #{e.message[0, 200]}")
  end
  if ENV["SQL_ONLY"]
    50.times { call.call }
    GC.disable
    row[:objects] = Array.new(3) { b = GC.stat(:total_allocated_objects); 10.times { call.call }; (GC.stat(:total_allocated_objects) - b) / 10.0 }.min
    GC.enable
    next row
  end
  warmup.times { call.call }
  window = ->(interval) { CensusCpu.measure(1, interval) { i = 0; while i < calls; call.call; i += 1; end } }
  # Interval 0 runs the window uninstrumented: under YJIT until two in a row compile nothing, then it is counted.
  tries = 0
  loop do
    still = 0
    while tries < 60 && still < (jit ? 2 : 1)
      before = counters.call
      GC.start
      window.call(0)
      tries += 1
      still = before == counters.call ? still + 1 : 0
    end
    GC.start
    GC.disable
    before = counters.call
    objects = GC.stat(:total_allocated_objects)
    w = window.call(1 << 28)
    objects = GC.stat(:total_allocated_objects) - objects
    flat = before == counters.call
    GC.enable
    row.update(ir: w[:work_ir].fdiv(calls), objects: objects.fdiv(calls), flat: flat, warm_windows: tries)
    break if flat || (tries += 1) >= 60
  end
  row
end
check_tree.call
File.write(ENV.fetch("OUT"), JSON.pretty_generate(tree: `git -C #{TREE} rev-parse HEAD`.strip, ruby: RUBY_DESCRIPTION, jit: jit,
  defaults: ENV.fetch("DEFAULTS", "8.1"), db: ActiveRecord::Base.lease_connection.adapter_name, calls: calls, warmup: warmup, cases: rows) + "\n")
errors = rows.select { _1[:error] }
puts "#{rows.size} cases, #{errors.size} errors, #{rows.count { _1[:flat] }} flat"
errors.each { puts "  #{_1[:case]}: #{_1[:error]}" }
