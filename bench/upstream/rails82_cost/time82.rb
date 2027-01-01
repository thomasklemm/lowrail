# frozen_string_literal: true

# The cases of percall_cases.rb in time instead of instructions: best and median of 40 blocks, GC outside. Log level info.

# Per-call cases on one Rails checkout: exact instructions, objects, SQL and a digest of the result.
#   percall.sh RAILS_TREE OUT.json [interp|yjit]   (ONLY=regexp, DB=postgresql, DEFAULTS=8.1, PART=1/4, LOG_LEVEL=info, SQL_ONLY=1: natively, SQL and objects only)
# A one-file production app with the same load_defaults on every tree. Instructions come from the census sampler
# under the patched Valgrind (counted; its samples are not used), with GC off in the window.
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
  config.log_level = ENV.fetch("LOG_LEVEL", "info").to_sym
  config.logger = Logger.new(File::NULL)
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
ActiveRecord::Base.lease_connection

require_relative "percall_schema"
require_relative "percall_cases"

only = Regexp.new(ENV.fetch("ONLY"))
now = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) }
Percall::CASES.select { |name, _| only.match?(name) }.each do |name, call|
  300.times { call.call }
  t = now.(); 20.times { call.call }; n = (4_000_000 / ((now.() - t) / 20.0)).clamp(5, 50_000).to_i
  best = Array.new(40) { GC.start(full_mark: false); GC.disable; t = now.(); i = 0; while i < n; call.call; i += 1; end; d = (now.() - t).fdiv(n); GC.enable; d }
  puts [ENV["LABEL"], RubyVM::YJIT.enabled? ? "yjit" : "interp", name, best.min.round(1), best.sort[20].round(1)].join("\t")
rescue => e
  warn "#{name}: #{e.class} #{e.message[0, 100]}"
end
check_tree.call
