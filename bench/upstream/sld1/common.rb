# TREE=base|head|altA|altB, or D=/path/to/a/rails/tree
SD = File.expand_path(__dir__)
ROOT = ENV["D"] || "#{SD}/#{ENV.fetch("TREE")}"
NAME = ENV["TREE"] || File.basename(ROOT)
ENV["BUNDLE_GEMFILE"] = "#{SD}/head/Gemfile"
%w[activesupport activemodel activerecord].each { $:.unshift "#{ROOT}/#{_1}/lib" }
require "bundler/setup"
%w[activesupport activemodel activerecord].each { $:.delete("#{ROOT}/#{_1}/lib"); $:.unshift "#{ROOT}/#{_1}/lib" }
require "active_support/all"; require "active_record"; require "tmpdir"
raise "wrong tree" unless ActiveRecord.method(:eager_load!).source_location[0].start_with?("#{ROOT}/")
ActiveRecord::Schema.verbose = false
$stdout.sync = true
def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
def sqlite(**o) = ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "#{Dir.mktmpdir}/x.sqlite3", **{ max_connections: 20 }.merge(o))
def users(c = ActiveRecord::Base.lease_connection) = c.create_table(:users, force: true) { |t| t.string :type; t.string :name }
def finish(label, threads, limit = 5)
  d = now + limit
  threads.each_value { |t| t.report_on_exception = false; (t.join([d - now, 0.001].max) rescue nil) }
  stuck = threads.select { |_, t| t.alive? }
  puts "#{NAME.ljust(5)} #{label}: #{stuck.empty? ? "finished" : "BLOCKED"} #{threads.to_h { |n, t| [n, t.alive? ? "stuck" : (t.value rescue "#{$!.class}: #{$!.message[0, 60]}")] }}"
  if ENV["STACK"]
    stuck.each { |n, t| puts "  -- #{n}"; puts t.backtrace.grep_v(/common\.rb|ractors\.rb/).first(Integer(ENV["STACK"])).map { |l| "     " + l.sub("#{ROOT}/", "").sub("#{SD}/", "") } }
  end
  stuck.empty?
end
