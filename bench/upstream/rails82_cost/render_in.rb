# frozen_string_literal: true

# RAILS_TREE=dir ruby render_in.rb  What `render` does for each shape of render_in, with and without locals and a block:
# result, arguments seen, deprecations, error. One line per case, to diff between checkouts.
require "bundler/inline"
tree = ENV.fetch("RAILS_TREE")
gemfile { source "https://rubygems.org"; %w[activesupport activemodel actionview actionpack].each { gem _1, path: "#{tree}/#{_1}" } }
require "action_controller"
require "action_view"
require "delegate"

$seen = []
SHAPES = {
  one: ->(o) { def o.render_in(c, &b) = ($seen << [:one, b&.call]; "one") },
  optional_second: ->(o) { def o.render_in(c, d = nil, &b) = ($seen << [:opt, d, b&.call]; "opt") },
  locals_key: ->(o) { def o.render_in(c, locals: :none, &b) = ($seen << [:key, locals, b&.call]; "key") },
  keyrest: ->(o) { def o.render_in(c, **k, &b) = ($seen << [:rest, k, b&.call]; "rest") },
  forwards: ->(o) { def o.render_in(...) = inner(...); def o.inner(c, &b) = ($seen << [:inner, b&.call]; "fwd") },
  splat: ->(o) { def o.render_in(*a, &b) = ($seen << [:splat, a.size, a[1..], b&.call]; "splat") },
  required_key: ->(o) { def o.render_in(c, locals:, &b) = ($seen << [:req, locals]; "req") },
  no_arguments: ->(o) { def o.render_in = "none" },
  raises_argument: ->(o) { def o.render_in(c, **) = ($seen << :ran; raise(ArgumentError, "inside")) },
  raises_argument_one: ->(o) { def o.render_in(c) = ($seen << :ran; raise(ArgumentError, "inside")) },
  raises_name: ->(o) { def o.render_in(c, **) = nope },
  html_safe: ->(o) { def o.render_in(c) = "<b>".html_safe },
  nil_result: ->(o) { def o.render_in(c) = nil },
  missing: ->(o) {},
}
ActionView.deprecator.behavior = ->(m, *) { $seen << [:deprecated, m.lines.first.strip[0, 90]] }
view = ActionView::Base.with_empty_template_cache.with_view_paths([])
events = []
ActiveSupport::Notifications.subscribe("render_template.action_view") { |*, p| events << p.slice(:locals) }
SHAPES.each do |name, define|
  { object: ->(o) { o }, delegator: ->(o) { SimpleDelegator.new(o) } }.each do |wrap, w|
    { none: [[], {}], empty: [[{}], {}], locals: [[{ a: 1 }], {}] }.each do |lname, (args, _)|
      [nil, -> { "block" }].each do |block|
        { positional: ->(o) { view.render(o, *args, &block) }, renderable: ->(o) { view.render(renderable: o, **(args.any? ? { locals: args[0] } : {}), &block) } }.each do |how, call|
          $seen.clear; events.clear
          o = Object.new; define.(o)
          r = begin call.(w.(o)).then { [_1.class, _1.to_s] } rescue "#{$!.class}: #{$!.message.gsub(/0x\h+/, "0x")[0, 110]}" end
          puts [name, wrap, lname, block ? :block : :no_block, how, r.inspect, $seen.inspect, events.size].join("\t")
        end
      end
    end
  end
end
