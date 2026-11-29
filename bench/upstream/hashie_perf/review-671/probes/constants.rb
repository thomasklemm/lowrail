# frozen_string_literal: true

# The returned suffix, the constants and Ractors: ruby constants.rb HASHIE_DIR
$LOAD_PATH.unshift File.join(ARGV.fetch(0), 'lib')
require 'hashie'
require 'logger'
Hashie.logger = Logger.new(nil)

def t(label)
  value = begin
    yield.inspect
  rescue Exception => e # rubocop:disable Lint/RescueException
    "#{e.class}: #{e.message[0, 70]}"
  end
  puts "#{label}: #{value}"
end

mash = Hashie::Mash.new
t('suffix of :a? is frozen, encoding') { s = mash.send(:_method_suffix, :a?); [s.frozen?, s.encoding] }
t('suffix of "a?" is frozen, encoding') { s = mash.send(:_method_suffix, 'a?'); [s.frozen?, s.encoding] }
t('same object on two calls') { mash.send(:_method_suffix, :a?).equal?(mash.send(:_method_suffix, :b?)) }
t('a caller appends to the suffix') { _, s = mash.send(:_method_name_and_suffix, :a=); s << 'x' }
t('suffix == and case with a US-ASCII literal') { s = mash.send(:_method_suffix, :a=); [s == '='.encode('US-ASCII'), ('='.encode('US-ASCII') === s)] }
t('SUFFIXES_BY_BYTE is private') { Hashie::Mash::SUFFIXES_BY_BYTE }
t('SUFFIXES_BY_BYTE shareable') { Ractor.shareable?(Hashie::Mash.const_get(:SUFFIXES_BY_BYTE)) } if defined?(Ractor)
t('ALLOWED_SUFFIXES shareable') { Ractor.shareable?(Hashie::Mash::ALLOWED_SUFFIXES) } if defined?(Ractor)
if defined?(Ractor)
  t('in a Ractor: a?, a=, respond_to?, strict') do
    r = Ractor.new do
      m = Hashie::Mash.new(a: 1)
      m.b = 2
      [m.a?, m.b, m.respond_to?(:c!), m.c_.class, m.prefix_method?(:a?)]
    end
    r.respond_to?(:value) ? r.value : r.take
  end
end
sub = Class.new(Hashie::Mash) { const_set(:ALLOWED_SUFFIXES, %w[?].freeze) }
t('a subclass with its own ALLOWED_SUFFIXES: a_, a?') { m = sub.new; [m.a_.class, m.a?] }
over = Class.new(Hashie::Mash) do
  def _method_suffix(name)
    name.to_s.end_with?('_') ? nil : super
  end
  private :_method_suffix
end
t('a subclass overriding _method_suffix: respond_to?(:a_), (:a?)') { m = over.new; [m.respond_to?(:a_), m.respond_to?(:a?)] }
# Replacing the public constant after load, as an application could to allow or drop a suffix.
Hashie::Mash.send(:remove_const, :ALLOWED_SUFFIXES)
Hashie::Mash.const_set(:ALLOWED_SUFFIXES, %w[? ! =].freeze)
t('after replacing ALLOWED_SUFFIXES without _: a_, respond_to?(:a_), prefix_method?') do
  m = Hashie::Mash.new('a' => 1)
  [m.a_, m.respond_to?(:a_), m.prefix_method?(:a_)]
end
