# RAILS=path/to/rails ruby --yjit rf1_ips.rb
require "bundler/inline"
gemfile do
  source "https://rubygems.org"
  gem "rails", path: ENV.fetch("RAILS")
  gem "benchmark-ips"
end
require "action_controller"
require "action_view"
ActionView::Base

lookup_context = ActionView::LookupContext.new([])
Benchmark.ips do |x|
  x.report('formats = ["*/*"]') { lookup_context.formats = ["*/*"] }
end
