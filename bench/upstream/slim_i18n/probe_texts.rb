# frozen_string_literal: true

# Generated texts and values through I18n.interpolate and interpolate_hash, for the split-text prototype (p3): encodings
# (also the same bytes in two encodings), broken Strings, value conversion and its order, String subclasses, handlers,
# raising values, results changed by the caller, and more texts than the cache keeps. Two rounds, so that the second one
# finds every text split. I18N_LIB=DIR/lib [SEED=1] [N=60000] ruby probe_texts.rb, then diff the outputs of two trees.
$LOAD_PATH.unshift(File.expand_path(ENV.fetch("I18N_LIB")))
require "i18n"
require "bigdecimal"
rng = Random.new(Integer(ENV.fetch("SEED", 1)))
$log = []
class Loud
  def initialize(name, text = name) = (@name, @text = name, text)
  def to_s = ($log << "#{@name}.to_s"; @text)
  def respond_to?(name, *) = ($log << "#{@name}?#{name}"; super)
end
class Sub < String
  def to_s = "never"
end
LITERALS = ["", "a", " b ", "é", "日本", "%", "%%", "%{", "}", "{x}", "%<", "%<x>d", "%<x>.2f", "%<name>s", "\\", "\\0", "\\1", "\n", "|", "%-", "$&", "ß%"].freeze
NAMES = %w[x y name x|y a1 _ missing é X count].freeze
ENCODINGS = [Encoding::UTF_8, Encoding::UTF_8, Encoding::UTF_8, Encoding::US_ASCII, Encoding::ISO_8859_1, Encoding::BINARY, Encoding::Shift_JIS, Encoding::UTF_16LE].freeze
VALUES = {
  string: -> { +"v" }, frozen: -> { "w" }, accent: -> { "ü" }, latin: -> { "ü".encode("ISO-8859-1") }, binary: -> { "\xFF".b }, broken: -> { "\xFF" },
  ascii: -> { "q".encode("US-ASCII") }, utf16: -> { "u".encode("UTF-16LE") }, sub: -> { Sub.new("s") }, int: -> { 65 }, float: -> { 1.5 }, big: -> { BigDecimal("1.20") },
  symbol: -> { :sym }, accent_symbol: -> { :"ö" }, nil: -> { nil }, false: -> { false }, array: -> { [1, "é"] }, loud: -> { Loud.new("l") }, loud_latin: -> { Loud.new("m", "ü".encode("ISO-8859-1")) },
  no_string: -> { Loud.new("n", 5) }, raising: -> { Class.new { def to_s = raise("to_s") }.new }, proc: -> { ->(v) { $log << "proc #{v.keys}"; v.size } }, proc_raise: -> { ->(_) { raise "proc" } },
  method: -> { "abc".method(:sub) }, placeholder: -> { "%{x}" }, backref: -> { "\\1\\0" }, empty: -> { "" }
}.freeze
show = ->(o) { o.is_a?(String) ? "#{o.class}:#{o.encoding}:#{o.valid_encoding?}:#{o.frozen?}:#{o.b.inspect}" : o.class.name }
texts = Array.new(Integer(ENV.fetch("N", 60_000)) / 20) do
  text = Array.new(rng.rand(1..5)) { rng.rand < 0.5 ? LITERALS.sample(random: rng) : "%{#{NAMES.sample(random: rng)}}" }.join
  encoding = ENCODINGS.sample(random: rng)
  text = begin
    encoding == Encoding::UTF_16LE ? text.encode(encoding) : (rng.rand < 0.5 ? text.encode(encoding) : text.dup.force_encoding(encoding))
  rescue EncodingError
    text.b
  end
  text += "\xFF".dup.force_encoding(text.encoding) if rng.rand < 0.03 && text.encoding.ascii_compatible?
  rng.rand < 0.05 ? Sub.new(text) : text
end
# The limit of the cache is reached long before the last text; the first texts stay split, later ones don't.
handlers = { default: nil, text: ->(k, v, s) { $log << "missing #{k} #{v.size} #{s.b.inspect}"; "M" }, nil: ->(*) {}, proc: ->(*) { ->(v) { "P#{v.size}" } } }
call = lambda do |label, text, values|
  %i[interpolate interpolate_hash].each do |m|
    $log.clear
    given = text.dup
    result = begin
      r = I18n.public_send(m, given, values)
      shown = "#{show.(r)} same=#{r.equal?(given)}"
      r << "!" if r.is_a?(String) && !r.frozen? # must not reach what is kept
      shown
    rescue Exception => e
      "#{e.class}: ".b + e.message.b.gsub(/0x\h+/n, "0x")
    end
    puts [label, m, show.(text), "=>", result, $log.map(&:b).join(",")].map { |part| part.to_s.b }.join(" ").gsub(/0x\h{16}/n, "0x")
  end
end
2.times do |round|
  order = round.zero? ? texts : texts.shuffle(random: rng)
  order.each_with_index do |text, i|
    5.times do |j|
      names = NAMES.sample(rng.rand(0..NAMES.size), random: rng)
      kinds = names.map { VALUES.keys.sample(random: rng) }
      values = names.zip(kinds).to_h { |n, k| [n.to_sym, VALUES[k].call] }
      values.default = 7 if rng.rand < 0.05
      name = handlers.keys.sample(random: rng)
      I18n.config.missing_interpolation_argument_handler = handlers[name]
      call.("#{round} #{i} #{j} #{name} #{names.zip(kinds)}", text, values)
    end
  end
end
