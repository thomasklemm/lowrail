# Real gems, ordinary threads, first use of an STI hierarchy. GEM=normalizers (README set-up) | torque (a model in its own PostgreSQL schema) | none
# Usage: gems.rb GEM MODELS(sti|single) N
GEM, MODELS, N = ARGV[0], ARGV[1], Integer(ARGV[2])
require "active_support/all"; require "active_record"; require "tmpdir"; $stdout.sync = true
src = File.expand_path("~/src")
if GEM == "normalizers" then $:.unshift "#{src}/active_record_normalizers/lib"; require "active_record_normalizers"
elsif GEM == "torque" then $:.unshift "#{src}/torque-postgresql/lib"; require "rails"; require "active_record/railtie"; require "torque-postgresql" end
if GEM == "torque" # its railtie sets the adapter up
  ENV["DATABASE_URL"] = "postgresql:///hooks_race?pool=20"; ENV["RAILS_ENV"] = "production"
  Class.new(Rails::Application) { def self.name = "GemApp"; config.root = Dir.mktmpdir; config.eager_load = false; config.secret_key_base = "x"; config.logger = Logger.new(nil) }
  Rails.application.initialize!; ActiveRecord::Base.establish_connection(ENV["DATABASE_URL"])
else
  ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "hooks_race", pool: 20)
end
ActiveRecord::Schema.verbose = false
C = ActiveRecord::Base.lease_connection
C.execute "create schema if not exists crm"; C.execute "drop table if exists crm.users"; C.execute "drop table if exists users"
C.execute "create table #{"crm." if GEM == "torque"}users (id bigserial primary key, type varchar, name varchar)"
def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
errors = Hash.new(0)
N.times do |i|
  %i[Admin Customer User ApplicationRecord].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  app = GEM == "normalizers" ? "include ActiveRecordNormalizers::NormalizesBlankStringsToNil; include ActiveRecordNormalizers::StripsLeadingAndTrailingWhitespaceFromStrings
    def self.inherited(k) = (super; k.add_normalization_of_blank_strings_to_nil; k.add_stripping_of_leading_and_trailing_whitespace_from_strings)" : ""
  Object.class_eval "class ApplicationRecord < ActiveRecord::Base; self.abstract_class = true; #{app}; end
    class User < ApplicationRecord; #{"self.schema = 'crm'" if GEM == "torque"}; end; class Admin < User; end; class Customer < User; end"
  models = MODELS == "sti" ? [User, Admin, Customer] : [User]
  C.schema_cache.clear!; start = Queue.new
  ts = 9.times.map { |j| Thread.new do
    start.pop; models[j % models.size].new(name: " x ").name
  rescue => e then errors["#{e.class}: #{e.message.lines.first.strip[0, 80]}"] += 1
  ensure ActiveRecord::Base.connection_handler.clear_active_connections! end }
  start.close; limit = now + 6; ts.each { _1.join([limit - now, 0.001].max) }
  stuck = ts.select(&:alive?); next if stuck.empty?
  puts "#{GEM} #{MODELS} on #{ActiveRecord.version}: BLOCKED at model #{i + 1} of #{N}, #{stuck.size} threads #{errors}"
  stuck.map { |t| t.backtrace.grep(/active_record|torque/).first(ENV["FULL"] ? 18 : 1).map { |l| l.sub(/.*\/lib\//, "") } }.tally.each { |l, n| puts "  #{n} at #{l.join("\n      ")}" }
  exit!(1)
end
puts "#{GEM} #{MODELS} on #{ActiveRecord.version}: #{N} models, no block #{errors}, name #{User.new(name: " x ").name.inspect}, table #{User.table_name}"
exit!(0)
