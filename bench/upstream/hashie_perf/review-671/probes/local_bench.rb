# frozen_string_literal: true

# Objects and CPU time per call of the bodies the change touches, on this machine:
#   ruby [--yjit|--zjit] local_bench.rb HASHIE_DIR
# The bodies are hashie's Duel benchmarks'. Time is the best of 15 rounds; it is a local reading, not a claim.
dir = ARGV.fetch(0)
$LOAD_PATH.unshift File.join(dir, 'lib')
require 'hashie'
require 'json'
require 'logger'
Hashie.logger = Logger.new(nil)

REPOSITORY = JSON.parse(File.read(File.join(dir, 'benchmarks/fixtures/repository.json')))
MASH = Hashie::Mash.new(REPOSITORY)
STRICT = Class.new(Hashie::Mash) { include Hashie::Extensions::Mash::StrictKeyAccess }.new(REPOSITORY)

def report(label, iterations = 100_000)
  2.times { iterations.times { yield } }
  GC.start
  before = GC.stat(:total_allocated_objects)
  iterations.times { yield }
  objects = (GC.stat(:total_allocated_objects) - before).fdiv(iterations)
  best = Float::INFINITY
  15.times do
    GC.start
    start = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID)
    iterations.times { yield }
    elapsed = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID) - start
    best = elapsed if elapsed < best
  end
  puts format('%-42s %8.2f objects %9.1f ns', label, objects, best * 1e9 / iterations)
end

report('read keys with suffixes') do
  MASH.private?
  MASH.owner!.login
  MASH.homepage_
end
report('read a missing key as a method') { MASH.missing }
report('write a new key as a method') { Hashie::Mash.new.name = 'Hello-World' }
report('overwrite a key as a method') { MASH.description = 'A first repository' }
report('respond_to? key, suffix, missing') do
  MASH.respond_to?(:name)
  MASH.respond_to?(:archived?)
  MASH.respond_to?(:missing)
end
report('strict: read a suffixed key') { STRICT.private? }
report('Mash.new: a nested JSON response', 2_000) { Hashie::Mash.new(REPOSITORY) }
report('Mash#dup: a nested Mash', 2_000) { MASH.dup }
