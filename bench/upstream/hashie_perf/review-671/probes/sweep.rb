# frozen_string_literal: true

# Differential sweep over method names in every encoding Ruby knows:
#   ruby sweep.rb HASHIE_DIR > rows.txt    (run on base and head, then diff)
# Names are every 1- and 2-byte sequence ending in a suffix byte (? ! = _), 4-byte ones for
# UTF-32, a stem plus each of them, and a curated list. Each goes in as a String and, where
# Ruby can intern it, as a Symbol.
$LOAD_PATH.unshift File.join(ARGV.fetch(0), 'lib')
require 'hashie'
require 'logger'
require 'stringio'

LOG = StringIO.new
Hashie.logger = Logger.new(LOG, formatter: ->(_s, _t, _p, msg) { "#{msg[0, 70]}\n" })

def show(value)
  case value
  when String then "S(#{value.encoding}:#{value.unpack1('H*')})"
  when Symbol then "Y(#{value.encoding}:#{value.name.unpack1('H*')})"
  when Array then "[#{value.map { |v| show(v) }.join(',')}]"
  when Hash then "{#{value.map { |k, v| "#{show(k)}=>#{show(v)}" }.join(',')}}"
  when Hashie::Mash then "M#{show(value.to_hash)}"
  else value.inspect
  end
end

def attempt
  show(yield).gsub(/0x\h+/, '0x')
rescue Exception => e # rubocop:disable Lint/RescueException
  "#{e.class}: #{e.message.b[0, 50].inspect}"
end

SUFFIX_BYTES = [0x3F, 0x21, 0x3D, 0x5F].freeze
STRICT = Class.new(Hashie::Mash) { include Hashie::Extensions::Mash::StrictKeyAccess }
DEFINE = -> { Class.new(Hashie::Mash) { include Hashie::Extensions::Mash::DefineAccessors } }
KEEP = Class.new(Hashie::Mash) { include Hashie::Extensions::Mash::KeepOriginalKeys }

def rows(tag, name)
  out = []
  # The suffix's bytes only: its encoding and frozen state are the meta rows.
  out << "#{tag} split #{attempt { n, s = Hashie::Mash.new.send(:_method_name_and_suffix, name); [n, s && s.unpack1('H*').to_sym] }}"
  out << "#{tag} suffix #{attempt { s = Hashie::Mash.new.send(:_method_suffix, name); s && s.unpack1('H*').to_sym }}"
  out << "#{tag} meta #{attempt { s = Hashie::Mash.new.send(:_method_suffix, name); s && [s.frozen?, s.encoding.to_s] }}"
  out << "#{tag} prefix_method? #{attempt { Hashie::Mash.new.prefix_method?(name) }}"
  stem = begin
    name.to_s.chop
  rescue StandardError
    nil
  end
  out << "#{tag} prefix_method?/stem #{attempt { Hashie::Mash.new(stem => 1).prefix_method?(name) }}" if stem
  out << "#{tag} respond_to? #{attempt { Hashie::Mash.new.respond_to?(name) }}"
  out << "#{tag} send #{attempt { m = Hashie::Mash.new; [m.public_send(name), m] }}"
  out << "#{tag} send(7) #{attempt { m = Hashie::Mash.new; [m.public_send(name, 7), m] }}"
  LOG.truncate(0)
  LOG.rewind
  out << "#{tag} []= #{attempt { m = Hashie::Mash.new; m[name] = 1; m }} log=#{LOG.string.inspect}"
  out << "#{tag} strict respond_to? #{attempt { STRICT.new.respond_to?(name) }}"
  out << "#{tag} strict send #{attempt { m = STRICT.new; [m.public_send(name), m] }}"
  out << "#{tag} strict send(7) #{attempt { m = STRICT.new; [m.public_send(name, 7), m] }}"
  out << "#{tag} define send #{attempt { m = DEFINE.call.new; [m.public_send(name), m, m.class.ancestors[1].instance_methods(false).sort] }}"
  out << "#{tag} define send(7) #{attempt { m = DEFINE.call.new; [m.public_send(name, 7), m, m.class.ancestors[1].instance_methods(false).sort] }}"
  out << "#{tag} keep send(7) #{attempt { m = KEEP.new; [m.public_send(name, 7), m] }}"
  out
end

def forms(string)
  list = [['str', string]]
  begin
    list << ['sym', string.to_sym]
  rescue EncodingError
    nil
  end
  list
end

curated = ['', '?', '!', '=', '_', '??', '?!', '_=', 'a', 'a?', 'a!', 'a=', 'a_', 'ab', 'a_b', 'a?b', "\u540d", "\u540d?",
           "\u540d=", "\u00e9_", "a\u0301?", "\u{1F600}!", "x\u0000?", "?\u0000", ' ?', "a\n=", 'zip', 'zip=', 'class',
           'class?', 'object_id_', 'nil?', '[]', '[]=', '==', '!=', '!', 'a==']
names = Encoding.list.reject(&:dummy?).sort_by(&:to_s).flat_map do |enc|
  seqs = SUFFIX_BYTES.map { |b| [b].pack('C') }
  seqs += (0..255).flat_map { |lead| SUFFIX_BYTES.map { |b| [lead, b].pack('CC') } }
  if enc.to_s.start_with?('UTF-32', 'UCS-4')
    seqs += (0..255).flat_map { |x| SUFFIX_BYTES.flat_map { |b| [[0, 0, x, b].pack('C*'), [b, x, 0, 0].pack('C*')] } }
  end
  seqs += ["\xFF".b, "\xE5".b, "\x83".b, "\xE5\x90".b, "\xFF?".b, "\xE5?".b, "\xE5\x90=".b]
  stem = begin
    'k'.encode(enc)
  rescue StandardError
    nil
  end
  made = seqs.flat_map { |s| [s.dup.force_encoding(enc), stem && (stem.b + s).force_encoding(enc)].compact }
  made += curated.filter_map do |c|
    c.encode(enc)
  rescue StandardError
    nil
  end
  made.map { |s| [enc, s] }
end
names.each do |enc, string|
  forms(string).each do |kind, name|
    tag = "#{enc} #{string.unpack1('H*')} #{kind}"
    rows(tag, name).each { |r| puts r }
  end
end
# Other things with to_s, which prefix_method?, respond_to? and the helpers accept.
[nil, 1, 1.5, :sym?, Object, [1], { a: 1 }, true].each do |other|
  puts "other #{other.inspect} prefix_method? #{attempt { Hashie::Mash.new('1' => 1).prefix_method?(other) }}"
  puts "other #{other.inspect} split #{attempt { n, s = Hashie::Mash.new.send(:_method_name_and_suffix, other); [n, s && s.unpack1('H*').to_sym] }}"
  puts "other #{other.inspect} suffix #{attempt { s = Hashie::Mash.new.send(:_method_suffix, other); s && s.unpack1('H*').to_sym }}"
  puts "other #{other.inspect} []= #{attempt { m = Hashie::Mash.new; m[other] = 1; m }}"
end
