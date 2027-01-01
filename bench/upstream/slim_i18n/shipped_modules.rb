# frozen_string_literal: true

# What i18n's own opt-in modules give for the README calls: Memoize (whole keys) and InterpolationCompiler (texts
# compiled at their placeholders): I18N_LIB=DIR/lib ruby --yjit shipped_modules.rb
require_relative "setup"
TREE = I18n.backend.translations
def measure(label)
  README_CALLS.each do |name, call|
    want = call.call
    20_000.times { call.call }
    GC.start
    GC.disable
    a = GC.stat(:total_allocated_objects)
    1000.times { call.call }
    objects = (GC.stat(:total_allocated_objects) - a) / 1000.0
    times = Array.new(15) { GC.start; t = Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID); 5000.times { call.call }; (Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID) - t) / 5000 * 1e9 }
    GC.enable
    printf("%-24s %-28s %5.1f objects %7.0f ns  %s\n", label, name, objects, times.sort[2], want.inspect)
  end
end
puts RUBY_DESCRIPTION
{ "Simple + Fallbacks" => [], "+ Memoize" => [I18n::Backend::Memoize], "+ InterpolationCompiler" => [I18n::Backend::InterpolationCompiler],
  "+ both" => [I18n::Backend::InterpolationCompiler, I18n::Backend::Memoize], "no modules, no Fallbacks" => nil }.each do |label, mods|
  backend = if mods then Class.new(I18n::Backend::Simple) { mods.each { |m| include m } }.new
            else Class.new { include I18n::Backend::Simple::Implementation }.new
            end
  TREE.each { |locale, texts| backend.store_translations(locale, Marshal.load(Marshal.dump(texts))) }
  I18n.backend = backend
  measure(label)
end
