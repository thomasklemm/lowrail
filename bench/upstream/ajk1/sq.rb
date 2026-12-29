# released solid_queue's concurrency key with keyword arguments, against RAILS; FLAG=1 tries a Rails-side fix
require "bundler/inline"
gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activesupport activejob].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" } }
require "active_support/all"; require "active_job"
if ENV["FLAG"]
  ActiveJob::Arguments::KeywordArguments.singleton_class.prepend(Module.new { def [](*args) = Hash.ruby2_keywords_hash(super(*args)) })
end
module SolidQueue; def self.default_concurrency_control_period = 180; end
module ActiveRecord; class Base; end; end unless defined?(ActiveRecord::Base)
load File.join(ENV.fetch("SQ"), "lib/active_job/concurrency_controls.rb")
class SyncJob < ActiveJob::Base
  include ActiveJob::ConcurrencyControls
  limits_concurrency key: ->(contact, **) { contact }
  def perform(contact, notify: true) = [contact, notify]
end
j = SyncJob.new("c1", notify: false)
puts "#{ActiveJob.gem_version} FLAG=#{ENV["FLAG"].inspect} #{j.arguments.last.class}"
begin; puts "concurrency_key: #{j.concurrency_key.inspect}"; rescue ArgumentError => e; puts "#{e.class}: #{e.message}"; end
puts "serialize: #{j.serialize["arguments"].inspect}; perform_now: #{j.perform_now.inspect}"
load ENV["THEN"] if ENV["THEN"]
