# frozen_string_literal: true

# What the frozen and whole-key tables cost: loading files, one store into a loaded backend, the first translation
# after it, and retained memory. I18N_LIB=DIR/lib ruby --yjit store_cost.rb
$LOAD_PATH.unshift(File.expand_path(ENV.fetch("I18N_LIB")))
require "i18n"
require "objspace"
require "tmpdir"
require "yaml"
clock = -> { Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID) * 1000 }
Dir.mktmpdir do |dir|
  locales = %w[en de fr es]
  locales.each do |l|
    25.times { |f| File.write("#{dir}/f#{f}.#{l}.yml", { l => { "m#{f}" => (0...20).to_h { |a| ["a#{a}", (0...10).to_h { |k| ["k#{k}", "Text #{l} #{f} #{a} #{k} for %{name}"] }] } } }.to_yaml) }
  end
  I18n.load_path = Dir["#{dir}/*.yml"].sort
  I18n.enforce_available_locales = false
  t = clock.()
  I18n.backend.eager_load!
  puts "#{RUBY_DESCRIPTION}\nload 100 files, 20,000 texts: #{(clock.() - t).round(1)} ms"
  GC.start
  loaded = ObjectSpace.memsize_of_all
  t = clock.()
  locales.each { |l| I18n.t("m1.a1.k1", locale: l, name: "x") }
  puts "first translation in each of 4 locales: #{(clock.() - t).round(2)} ms"
  GC.start
  puts "memory: #{(loaded / 1e6).round(2)} MB loaded, +#{((ObjectSpace.memsize_of_all - loaded) / 1e6).round(2)} MB after them"
  stores = Array.new(200) { |i| t = clock.(); I18n.backend.store_translations(:en, x: { "n#{i}": "v" }); clock.() - t }.sort[100]
  both = Array.new(50) { |i| I18n.backend.store_translations(:en, x: { "p#{i}": "v" }); t = clock.(); I18n.t("m1.a1.k1", name: "x"); clock.() - t }.sort[25]
  puts "one store: #{(stores * 1000).round(1)} us; the translation after a store: #{(both * 1000).round(1)} us (medians)"
end
