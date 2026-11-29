# frozen_string_literal: true

# Side exits and send fallbacks on the suffix paths: ruby --zjit --zjit-stats zjit_stats.rb HASHIE_DIR 2> stats.txt
dir = ARGV.fetch(0)
$LOAD_PATH.unshift File.join(dir, 'lib')
require 'hashie'
require 'json'
require 'logger'
Hashie.logger = Logger.new(nil)
MASH = Hashie::Mash.new(JSON.parse(File.read(File.join(dir, 'benchmarks/fixtures/repository.json'))))
200_000.times do
  MASH.private?
  MASH.owner!.login
  MASH.homepage_
  MASH.missing
  MASH.description = 'A first repository'
  Hashie::Mash.new.name = 'Hello-World'
  MASH.respond_to?(:name)
  MASH.respond_to?(:archived?)
  MASH.respond_to?(:missing)
end
