# Facts for the keyword-splat fix, against RAILS: subclass kept, positional stays positional, warnings, wire format, identity.
require "bundler/inline"
gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activesupport activejob].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" } }
require "active_support/all"; require "active_job"
Warning[:deprecated] = true; $VERBOSE = true
warned = []
Warning.singleton_class.prepend(Module.new { define_method(:warn) { |m, **| warned << m } })
ActiveJob::Base.logger = nil
class ProbeJob < ActiveJob::Base
  def perform(*args, **kw) = [args, kw]
end
def recv(*args, **kw) = [args, kw]
KA = ActiveJob::Arguments.const_defined?(:KeywordArguments) ? ActiveJob::Arguments::KeywordArguments : Hash
puts "#{RUBY_DESCRIPTION} #{ActiveJob.version}"
flagged = Hash.ruby2_keywords_hash(KA[{ a: 1 }])
puts "subclass kept: #{flagged.class}, flag: #{Hash.ruby2_keywords_hash?(flagged)}"
cases = { kw: ProbeJob.new(1, k: 2), positional_hash: ProbeJob.new(1, { k: 2 }), positional_only_hash: ProbeJob.new({ k: 2 }),
  hash_and_kw: ProbeJob.new({ a: 1 }, k: 2), hwia: ProbeJob.new(1, { k: 2 }.with_indifferent_access), string_kw: ProbeJob.new(1, "k" => 2),
  empty_kw: ProbeJob.new(1, **{}), empty_hash: ProbeJob.new(1, {}), nested: ProbeJob.new([{ k: 2 }], k: { z: 1 }), none: ProbeJob.new }
cases.each do |name, job|
  back = ProbeJob.deserialize(JSON.parse(JSON.generate(job.serialize)))
  performed = back.perform_now
  puts [name, "new", recv(*job.arguments), "restored", recv(*back.arguments), "perform_now", performed, "last", back.arguments.last.class,
    "wire", job.serialize["arguments"], "again", ProbeJob.new(*back.arguments).serialize["arguments"] == job.serialize["arguments"],
    "extract_options!", back.arguments.dup.extract_options!, "dup/merge", recv(*[*back.arguments[0...-1], back.arguments.last.dup]) ].map(&:inspect).join(" ")
end
puts "warnings: #{warned.grep(/ruby2_keywords|deprecat/).uniq.inspect}"
