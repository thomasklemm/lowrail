# frozen_string_literal: true
# Own check of the two rises: one-argument render_in, and id. Objects are exact; ns is the best of 15 blocks.
# Run from /tmp/now/activerecord with -I for the tree's libs. Prints one TSV line per case.
require "active_record"
require "action_view"
ActionView.deprecator.silenced = true
require "logger"
# As in production: log level info, so the debug-level render event has no listener.
level = ENV.fetch("LEVEL", "info")
[ActionView::Base, ActiveRecord::Base].each { _1.logger = Logger.new(File::NULL, level: level) }
ActiveSupport::LogSubscriber.logger = ActionView::Base.logger if ActiveSupport::LogSubscriber.respond_to?(:logger=)
ActiveSupport.event_reporter.debug_mode = false if ActiveSupport.event_reporter.respond_to?(:debug_mode=)
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:posts) { |t| t.string :title; t.text :body; t.integer :author_id; t.timestamps }
end
class Post < ActiveRecord::Base; end
Post.create!(title: "a", body: "b", author_id: 1)
post = Post.first
One = Class.new { def render_in(view, &) = "x" }
Opt = Class.new { def render_in(view, **, &) = "x" }
view = ActionView::Base.with_empty_template_cache.with_view_paths([])
deep = ->(n, &b) { n == 0 ? b.call : deep.(n - 1, &b) }
one, opt = One.new, Opt.new
CASES = {
  "render one-arg" => [2_000, -> { view.render(one) }],
  "render one-arg, 60 frames" => [2_000, -> { deep.(60) { view.render(one) } }],
  "render keywords" => [5_000, -> { view.render(opt) }],
  "id" => [50_000, -> { post.id }],
  "title" => [50_000, -> { post.title }],
  "to_key" => [50_000, -> { post.to_key }],
}
stray = $LOADED_FEATURES.grep(%r{/(active(support|model|record)|actionview)/lib/}).reject { _1.start_with?(ENV.fetch("TREE")) }
abort "mixed: #{stray.first}" if stray.any?
CASES.each do |name, (n, call)|
  i = 0; while i < n; call.call; i += 1; end
  GC.start; GC.disable
  b = GC.stat(:total_allocated_objects); 10.times { call.call }; objects = (GC.stat(:total_allocated_objects) - b) / 10.0
  GC.enable
  ns = Array.new(15) { GC.start; t = Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond); i = 0; while i < n; call.call; i += 1; end; (Process.clock_gettime(Process::CLOCK_MONOTONIC, :nanosecond) - t).fdiv(n) }.min
  puts [ENV["LABEL"], RubyVM::YJIT.enabled? ? "yjit" : "interp", name, objects, ns.round(1)].join("\t")
end
