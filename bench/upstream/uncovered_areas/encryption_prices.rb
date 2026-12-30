# frozen_string_literal: true

# Per-call price of encryption, no app: the same table with plain and encrypted columns. Prints µs of CPU and objects per call,
# then µs of three encryption steps. Its Gemfile names the Rails tree and sqlite3:
#   RUBY_GC_HEAP_INIT_BYTES=67108864 N=100 WARM=1500 BUNDLE_GEMFILE=... taskset -c 2 bundle exec ruby [--yjit|--zjit] encryption_prices.rb
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Encryption.configure(primary_key: "p" * 32, deterministic_key: "d" * 32, key_derivation_salt: "s" * 32)
ActiveRecord::Base.partial_inserts = false
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  %w[plains secs].each { |t| create_table(t) { |c| c.string :login; 5.times { |i| c.text "s#{i}" }; c.string :email, index: true; c.integer :n; c.json :data; c.timestamps } }
end
class Plain < ActiveRecord::Base; end
class Sec < ActiveRecord::Base
  encrypts(*5.times.map { "s#{_1}" })
  encrypts :email, deterministic: true
end
DATA = { "items" => Array.new(40) { { "id" => _1, "name" => "item #{_1}", "amount" => _1 * 1.5 } } }
[Plain, Sec].each { |m| 50.times { |i| m.create!(login: "a", s0: "x0", s1: "x1" * 10, s2: "x2", s3: "x3", s4: "t" * 400, email: "a#{i}@b.c", n: 1, data: DATA) } }
CASES = {}
K = [0]
{ "plain" => Plain, "encrypted" => Sec }.each do |name, m|
  all = 5.times.map { :"s#{_1}" } + [:email]
  CASES["find, no read #{name}"] = -> { m.find(1) }
  CASES["find, read 1 #{name}"] = -> { m.find(1).s0 }
  CASES["find, read 6 #{name}"] = -> { r = m.find(1); all.each { r.public_send(_1) } }
  CASES["find_by email #{name}"] = -> { m.find_by(email: "a7@b.c") }
  CASES["list 50, read 6 each #{name}"] = -> { m.all.to_a.each { |r| all.each { r.public_send(_1) } } }
  CASES["update n, none read #{name}"] = -> { m.find(1).update!(n: K[0] += 1) }
  CASES["read 6, update n #{name}"] = -> { r = m.find(1); all.each { r.public_send(_1) }; r.update!(n: K[0] += 1) }
  CASES["update s0 #{name}"] = -> { m.find(1).update!(s0: "v#{K[0] += 1}") }
end
CASES["read json, update n"] = -> { r = Plain.find(1); r.data; r.update!(n: K[0] += 1) }
n = Integer(ENV.fetch("N", "300"))
def cpu = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID)
warm = Integer(ENV.fetch("WARM", "3000"))
CASES.each_value { |c| warm.times { c.call } }
samples = Hash.new { |h, k| h[k] = [] }
objects = {}
25.times do
  CASES.each do |name, c|
    GC.start; GC.disable
    o = GC.stat(:total_allocated_objects); t = cpu
    i = 0
    while i < n
      c.call
      i += 1
    end
    samples[name] << (cpu - t) / n * 1e6
    objects[name] = (GC.stat(:total_allocated_objects) - o).fdiv(n)
    GC.enable
  end
end
samples.each { |k, v| puts format("%s\t%.2f\t%.1f", k, v.sort[v.size / 10], objects[k]) }
g = ActiveRecord::Encryption::Cipher::Aes256Gcm
t = Sec.type_for_attribute(:email)
{ "iv_length" => -> { g.iv_length }, "deterministic serialize" => -> { t.serialize("a7@b.c") }, "deserialize" => (x = Sec.type_for_attribute(:s0); y = x.serialize("x0"); -> { x.deserialize(y) }) }.each do |n, c|
  5000.times { c.call }
  v = 15.times.map { GC.start; a = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID); 2000.times { c.call }; (Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID) - a) / 2000 * 1e6 }
  puts format("%s\t%.2f", n, v.sort[7])
end
