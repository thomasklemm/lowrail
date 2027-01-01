# frozen_string_literal: true

# Differential probe: prints one line per observation, so two i18n trees can be compared.
#   I18N_LIB=DIR/lib ruby probe.rb > out.txt      (probe.sh runs base and candidates and compares)
# The key and option lists follow slim-i18n's test/quick_test.rb (MIT, Copyright (c) 2026 Sampo Kuokkanen).
$LOAD_PATH.unshift(File.expand_path(ENV.fetch("I18N_LIB")))
Warning[:deprecated] = false
require "i18n"
require "date"
require "i18n/backend/fallbacks"
B = I18n::Backend
I18n.enforce_available_locales = false

class Text < String; def gsub(*) = super.then { |s| "#{s}~" }; end
class Loud # records what i18n asks a value
  LOG = []
  def initialize(name) = @name = name
  def to_s = (LOG << "#{@name}.to_s"; @name)
  def respond_to?(m, all = false) = (LOG << "#{@name}.respond_to?(#{m})" if %i[call to_str to_ary].include?(m); super)
end
SEEN = []
def show(v, depth = 0)
  case v
  when I18n::MissingTranslation then "Missing(#{v.locale.inspect},#{v.key.inspect},#{depth > 2 ? "" : show(v.options, depth + 1)})"
  when String then "#{v.class}:#{v.dump}:#{v.encoding}#{":frozen" if v.frozen?}"
  when Hash then "#{v.class}{#{v.map { |k, x| "#{k.inspect}=>#{depth > 3 ? x.class : show(x, depth + 1)}" }.join(", ")}}"
  when Array then "#{v.class}[#{v.map { |x| show(x, depth + 1) }.join(", ")}]"
  when Proc, Method then "Proc"
  when Loud, B::Base, Module then v.class.name
  else v.inspect.gsub(/0x\h+/, "0x")
  end
end
def observe(label)
  Loud::LOG.clear
  SEEN.clear
  result = begin
    show(catch(:exception) { yield })
  rescue StandardError, NotImplementedError => e
    "#{e.class}: #{e.message.gsub(/0x\h+/, "0x").b.dump}"
  end
  puts "#{label} => #{result} #{Loud::LOG.join(",")} #{SEEN.join(";")}".b.gsub(/0x\h+/i, "0x").gsub(ENV["I18N_LIB"].b, "LIB").rstrip
end

TEXTS = {
  en: {
    plain: "Plain", empty: "", named: "Hi %{name}, %{name}!", two: "%{a}%{b}", percent: "100%% of %{name}", only_percent: "100%%",
    printf: "%<count>.2f", pipe: "%{a|b}", reserved: "%{scope} and %{name}", escaped_reserved: "%%{scope}", number: 5, yes: true, no: false,
    lone: "50% of it", broken_percent: "%{", list: ["%{name}", "b", ["%{name}"]], float: 1.5, symbol_list: [:a],
    link: :"deep.er", linked: :deep, broken: :"not.there", chain_link: :link, called: ->(key, **v) { SEEN << "called(#{show(key)},#{show(v)})"; "#{v[:name]} %{name}" },
    gives_symbol: ->(*, **) { :plain }, gives_nil: ->(*, **) { nil }, gives_proc: ->(*, **) { ->(*, **v) { SEEN << show(v); "inner" } },
    gives_missing: ->(*, **) { I18n::MissingTranslation.new(:en, :gone, {}) }, throws: ->(*, **) { throw :exception, I18n::MissingTranslation.new(:en, :thrown, {}) },
    throws_other: ->(*, **) { throw :exception, :other }, raises: ->(*, **) { raise "boom" },
    things: { zero: "none", one: "one thing", other: "%{count} things" }, no_one: { other: "%{count}" }, only_one: { one: "1" },
    nil_zero: { zero: nil, one: "a", other: "b" }, called_form: { one: ->(*, **) { "x" }, other: :plain }, attributed: { attributes: { a: "b" }, one: "o", other: "p" },
    deep: { er: "Deeper", named: "%{name} below", "1": "one", 2 => "two", true => "yes" }, "dotted.key": "never found",
    utf16: "a%{name}".encode("UTF-16LE"), invalid: "\xff %{name}", binary: "\xff%{name}".b, text: Text.new("T %{name}"),
    i18n: { plural: { rule: ->(n) { n == 1 ? :one : (n == 2 ? :two : :other) } } },
    date: { formats: { default: "%Y-%m-%d", long: "%A %^B %%a %p", called: ->(d, **) { "%d" } }, day_names: %w[Su Mo Tu We Th Fr Sa], abbr_day_names: %w[s m t w t f s],
            month_names: [nil, *%w[Ja Fe Ma Ap My Jn Jl Au Se Oc No De]], abbr_month_names: [nil, *"a".."l"] },
    time: { formats: { default: "%a, %d %b %P", short: "%H" }, am: "am", pm: "pm" }
  },
  de: { plain: "Einfach", things: { one: "ein Ding", other: "%{count} Dinge" }, named: "Hallo %{name}", link: :plain, only_link: :only_en, nil_text: nil,
        called: ->(key, **v) { SEEN << "de(#{show(v)})"; nil }, i18n: { plural: { rule: ->(n) { n == 1 ? :one : :other } } } },
  "de-AT": { plain: "Eh einfach" }
}.freeze
KEYS = [:plain, "plain", :empty, :named, :two, :percent, :only_percent, :printf, :pipe, :reserved, :escaped_reserved, :number, :yes, :no, :lone, :broken_percent, :list,
  :float, :symbol_list, :link, :linked, "linked.er", :broken, :chain_link, :called, :gives_symbol, :gives_nil, :gives_proc, :gives_missing, :throws, :throws_other, :raises,
  :things, "things.one", :no_one, :only_one, :nil_zero, :called_form, :attributed, "deep.er", :"deep..er", "deep.named", "deep.1", "deep.2", "deep.true", :"dotted.key",
  :missing, "deep.missing", "plain.below", :utf16, :invalid, :binary, :text, :only_link, :nil_text, "", nil, 1, [:plain, :named]].freeze
OPTIONS = [{}, { name: "Ann" }, { name: nil }, { name: :sym, other: 1 }, { name: ->(v) { "called#{v.size}" } }, { name: Loud.new("loud") }, { name: "%{name}" }, { a: 1, b: "%{a}" },
  { "a|b": 1 }, { "name" => "s" }, { count: 0 }, { count: 1 }, { count: 2, name: "x" }, { count: 1.0 }, { count: nil }, { count: "1" }, { name: "\xe4".b }, { name: "é" },
  { default: "D %{name}", name: "x" }, { default: :plain }, { default: [:missing, :plain] }, { default: [:missing, "S"] }, { default: [:things, "S"], count: 2 },
  { default: ["S", :plain] }, { default: [nil, :plain] }, { default: [] }, { default: [[:missing, :plain], "S"] }, { default: :list }, { default: [:called, "S"], name: 1 }, { default: "S", fallback: false },
  { default: :link, scope: :deep }, { default: 5 }, { default: false }, { default: { a: "%{name}" }, name: 1 }, { default: ->(k, **v) { SEEN << show(v); "p %{name}" }, name: 2 },
  { default: nil }, { default: "" }, { default: :link }, { default: :throws }, { scope: :deep }, { scope: [:deep] }, { scope: "deep", name: "x" }, { scope: [] }, { separator: "|" },
  { resolve: false }, { resolve: false, default: :plain }, { skip_interpolation: true, name: "x" }, { deep_interpolation: true, name: "x" }, { fallback: false }, { fallback: true, name: "x" },
  { format: :a }, { object: 1 }, { object: 1, default: ->(o, **v) { SEEN << show([o, v]); "o" } }, { fallback_in_progress: true }, { exception_handler: ->(*a) { show(a) } }].freeze

module Recorder # a custom backend's view of each hook
  def resolve_entry(l, o, s, opts = {}) = (SEEN << "entry#{show([l, o, s, opts])}"; super)
  def on_fallback(*a) = (SEEN << "fell#{show(a)}"; super)
  def default(l, o, s, opts = {}) = (SEEN << "default#{show([l, o, s, opts])}"; super)
end
module Shout; def interpolate(*) = super.then { |v| v.is_a?(String) ? v.upcase : v }; end
module Links; def resolve(l, o, s, opts = {}) = s == :plain ? "own" : super; end
def simple(*mods) = Class.new(B::Simple) { mods.each { |m| include m } }.new
BACKENDS = {
  "Simple" => -> { simple }, "Fallbacks" => -> { simple(B::Fallbacks) }, "Pluralization+Fallbacks" => -> { simple(B::Pluralization, B::Fallbacks) },
  "Recorder" => -> { simple(B::Fallbacks, Recorder) }, "Own interpolate" => -> { simple(B::Fallbacks, Shout) }, "Own resolve" => -> { simple(Links, B::Fallbacks) },
  "Own resolve, no Fallbacks" => -> { simple(Links) }, "Memoize" => -> { simple(B::Memoize, B::Fallbacks) }, "Cascade" => -> { simple(B::Cascade, B::Fallbacks) },
  "Compiler" => -> { simple(B::InterpolationCompiler, B::Fallbacks) }, "Metadata" => -> { simple(B::Metadata, B::Fallbacks) },
  "Chain" => -> { Class.new(B::Chain) { include B::Fallbacks }.new(simple(B::Fallbacks), simple) }
}.freeze
def apart = ($stdout.flush; pid = fork { yield; $stdout.flush }; Process.wait(pid); $?.success? || abort("a forked section failed"))
matrix = ->(backends) do
  I18n.fallbacks = I18n::Locale::Fallbacks.new(:en, "de-AT": :de)
  backends.each do |name, build|
    I18n.backend = begin
      build.call
    rescue StandardError, LoadError => e
      puts "K #{name} not available: #{e.class}" # slim-i18n leaves some backends out
      next
    end
    TEXTS.each do |locale, texts|
      texts = texts.except(:utf16, :invalid, :binary) if name == "Compiler" # unmodified i18n can't compile them
      texts = texts.except(*ENV.fetch("SKIP_TEXTS", "").split(",").map(&:to_sym))
      (name == "Chain" ? I18n.backend.backends.first : I18n.backend).store_translations(locale, texts)
    end
    [:en, :de, :"de-AT", :fr, "de"].each do |locale|
      KEYS.product(OPTIONS) do |key, options|
        label = "#{name} #{locale.inspect} #{key.inspect} #{show(options)}"
        observe("T #{label}") { I18n.t(key, **options, locale: locale) }
        next if key.is_a?(Array)
        given = options.dup
        observe("B #{label}") { [I18n.backend.translate(locale, key, given), given] }
        observe("F #{label}") { I18n.backend.translate(locale, key, options.dup.freeze) } if locale == :de
      end
      [Date.new(2026, 3, 1), Time.utc(2026, 11, 3, 15), DateTime.new(2026, 1, 1), nil, 5].product([nil, :default, :long, :short, :called, :nope, "%a %^A %b %%B %p", "%d"]) do |o, f|
        observe("L #{name} #{locale.inspect} #{o.inspect} #{f.inspect}") { I18n.l(o, locale: locale, format: f) }
      end
    end
  end
end
if %w[all matrix].include?(ENV.fetch("PROBE", "all"))
  matrix.(BACKENDS)
  # Backend::Simple itself, which apps and Rails use with modules included into it.
  { "Simple itself" => [], "Simple itself+Fallbacks" => [B::Fallbacks], "Simple itself+Pluralization+Fallbacks" => [B::Pluralization, B::Fallbacks],
    "Simple itself+Recorder" => [B::Fallbacks, Recorder], "Simple itself+own interpolate" => [Shout], "Simple itself+own resolve" => [Links, B::Fallbacks] }.each do |name, mods|
    apart { mods.each { |m| B::Simple.include(m) }; matrix.({ name => -> { B::Simple.new } }) }
  end
end

# Changes at run time: stores, in-place changes, reload, modules and singleton methods added after the first translation.
if %w[all changes].include?(ENV.fetch("PROBE", "all"))
  I18n.fallbacks = [:en]
  fresh = -> { simple(B::Fallbacks) }
  setup = -> { I18n.backend = fresh.call.tap { |b| b.store_translations(:en, a: "1", h: { x: "X", l: %w[p q] }, link: :"h.x") } }
  twice = ->(label, *keys) { 2.times { keys.each { |k| observe("C #{label} #{k}") { I18n.t(k) } } } }
  changes = { "store" => -> { I18n.backend.store_translations(:en, a: "2", h: { x: "Y" }) },
    "in place" => -> { I18n.backend.translations[:en][:a] = "3"; I18n.backend.translations[:en][:h][:x] = "Z" },
    "new locale in place" => -> { I18n.backend.translations[:xx][:a] = "xx"; I18n.backend.translations[:xx][:a] },
    "deleted" => -> { I18n.backend.translations[:en].delete(:a) },
    "returned hash" => -> { I18n.t(:h)[:x] = "changed" },
    "returned array" => -> { I18n.t(:"h.l") << "r" },
    "returned text" => -> { I18n.t(:a) << "!" },
    "text in the table" => -> { I18n.backend.translations[:en][:a].frozen? ? nil : I18n.backend.translations[:en][:a].replace("4") },
    "reload" => -> { I18n.backend.reload! },
    "singleton lookup" => -> { I18n.backend.define_singleton_method(:lookup) { |*| "mine" } },
    "extend" => -> { I18n.backend.extend(Shout) },
    "include later" => -> { I18n.backend.class.include(Links) },
    "separator" => -> { I18n.default_separator = "|" },
    "link target" => -> { I18n.backend.store_translations(:en, h: { x: "via link" }) }
  }
  run = ->(label, change) do
    setup.call
    twice.("before #{label}", :a, "h.x", :link, :h, :"h.l")
    observe("C change #{label}") { change.call }
    twice.("after #{label}", :a, "h.x", "h|x", :link, :h, :"h.l")
    observe("C other locale #{label}") { I18n.t(:a, locale: :xx, fallback: false) }
    I18n.default_separator = "."
  end
  changes.each { |label, change| run.(label, change) }
  changes.each do |label, change|
    apart { B::Simple.include(B::Fallbacks); fresh = -> { B::Simple.new }; run.("#{label} (Simple itself)", change) }
  end
end

# Interpolation patterns, which can be replaced or changed in place at any time.
if %w[all patterns].include?(ENV.fetch("PROBE", "all"))
  strings = ["%{x} {{x}} %%{x} %<x>d %<x>.2f %", "{{x}}", "%{x|y}", "%<x>s", "%{missing}", "%{scope}", "plain", "50%", "%{x}".encode("UTF-16LE"), "\xff%{x}", "\xff%{x}".b, Text.new("%{x}"), "%{x}".dup, :sym, nil, 5]
  values = [{ x: 1 }, { x: "1", "x|y": 2 }, { x: nil }, { x: ->(v) { v.keys } }, { x: Loud.new("l") }, {}, Hash.new(7), nil, [[:x, 1]]]
  check = ->(label) do
    strings.product(values).each { |s, v| observe("I #{label} #{show(s)} #{show(v)}") { r = I18n.interpolate(s, v); [r, r.equal?(s)] } }
  end
  default = I18n::DEFAULT_INTERPOLATION_PATTERNS
  check.("untouched")
  patterns = I18n.config.interpolation_patterns
  patterns << /\{\{(\w+)\}\}/
  check.("appended")
  patterns.pop
  check.("popped")
  patterns[1] = /\{\{(\w+)\}\}/
  check.("replaced in place")
  patterns.replace(default)
  check.("restored in place")
  patterns.reverse!
  check.("reversed")
  { "same array" => default, "equal copies" => default.map { |r| Regexp.new(r.source, r.options) }, "only percent" => [/%%/], "empty" => [], "String pattern" => ["%{x}"],
    "one Regexp" => /%\{(\w+)\}/, "subclass" => Class.new(Array).new(default), "frozen" => [default[1]].freeze, "nil" => nil }.each do |label, value|
    I18n.config.interpolation_patterns = value
    check.(label)
  end
  I18n.config.interpolation_patterns = nil
  I18n.config.missing_interpolation_argument_handler = ->(*a) { show(a) }
  check.("missing handler")
  I18n.config.missing_interpolation_argument_handler = nil
end

# The locale across fibers and threads, and configurations of one's own.
if %w[all locale].include?(ENV.fetch("PROBE", "all"))
  I18n.backend = simple.tap { |b| b.store_translations(:en, a: "en"); b.store_translations(:de, a: "de") }
  I18n.config = I18n::Config.new
  observe("S default") { I18n.locale }
  observe("S child fiber") { I18n.locale = :de; [Fiber.new { a = I18n.locale; I18n.locale = :fr; [a, I18n.locale] }.resume, I18n.locale] }
  observe("S child thread") { [Thread.new { a = I18n.locale; I18n.locale = :fr; [a, I18n.locale] }.value, I18n.locale] }
  observe("S child config") { [Fiber.new { I18n.config.equal?(I18n.config) }.resume, I18n.config.class] }
  observe("S held config") { c = I18n.config; I18n.locale = :en; c.locale }
  observe("S written config") { I18n.config.locale = :de; [I18n.locale, I18n.config.locale] }
  observe("S instance variable") { I18n.config.instance_variable_get(:@locale) }
  observe("S own class") { I18n.config = Class.new(I18n::Config) { def locale = :own }.new; [I18n.locale, I18n.t(:a, default: "-")] }
  observe("S set!") { I18n::Config.new.with(locale: :de).set!; a = [I18n.locale, I18n.config.frozen?]; I18n.locale = :en; [a, I18n.locale, I18n.config.frozen?] }
  observe("S new default after with_locale") { I18n.config = I18n::Config.new; I18n.with_locale(:de) {}; I18n.default_locale = :fr; I18n.locale.tap { I18n.default_locale = :en } }
  observe("S disabled") { I18n.locale = false; I18n.t(:a) }
end
