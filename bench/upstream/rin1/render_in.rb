require "action_view"; require "action_controller"; require "delegate"
$dep = []
ActionView.respond_to?(:deprecator) && ActionView.deprecator.behavior = ->(m, *) { $dep << m[/Action View support[^.]*/] }
class Comp; def initialize(t = "hi") = @t = t; def render_in(view_context, &block) = "<b>#{@t}#{block ? view_context.capture(&block) : ""}</b>".html_safe; def format = :html; end
class Comp2 < Comp; def render_in(view_context, **o, &block) = super(view_context, &block); end
class ByDelegate; def initialize(c) = @c = c; attr_reader :c; delegate :render_in, to: :c; end
class ByDots; def initialize(c) = @c = c; def render_in(...) = @c.render_in(...); end
class BySplat; def initialize(c) = @c = c; def render_in(*args, &block) = @c.render_in(*args, &block); end
class ByMissing; def initialize(c) = @c = c; def respond_to_missing?(n, p = false) = n == :render_in || super; def method_missing(n, *a, **k, &b) = n == :render_in ? @c.render_in(*a, **k, &b) : super; end
class ByForwardable; extend Forwardable; def initialize(c) = @c = c; def_delegators :@c, :render_in; end
class OptHash; def render_in(ctx, opts = {}) = "opts=#{opts.inspect}"; end
class Opt; def render_in(ctx = nil) = "ok"; end
class Raises; def render_in(ctx) = raise(ArgumentError, "mine"); end
class RaisesK; def render_in(ctx, **) = raise(ArgumentError, "mine"); end
V = Class.new(ActionView::Base) { def self.name = "V" }.with_empty_template_cache.empty
class CtrlController < ActionController::Base; end
def t(n) = ($dep.clear; r = (yield rescue "#{$!.class}: #{$!.message.lines.first.strip}"); puts "#{n}: #{r}#{" [deprecated]" if $dep.any?}")
[Comp, Comp2].each { |k| c = k.new
 { "self" => c, "delegate" => ByDelegate.new(c), "dots" => ByDots.new(c), "splat" => BySplat.new(c), "missing" => ByMissing.new(c), "SimpleDelegator" => SimpleDelegator.new(c), "Forwardable" => ByForwardable.new(c) }.each { |n, o|
  t("#{k} #{n} view") { V.render(o) }; t("#{k} #{n} block") { V.render(o) { "x" } }; t("#{k} #{n} renderable:") { V.render(renderable: o) }; t("#{k} #{n} ctrl") { CtrlController.render(o) } } }
t("OptHash") { V.render(OptHash.new) }; t("Opt") { V.render(Opt.new) }; t("Raises") { V.render(Raises.new) }; t("RaisesK") { V.render(RaisesK.new) }
