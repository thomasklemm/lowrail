# frozen_string_literal: true

# The pasteable repro: ruby -Ilib repro.rb
require 'hashie'

name = '得点'.encode('Windows-31J') # "score"; 点 is the bytes 93 5F, and 5F is "_"
mash = Hashie::Mash.new
p name.bytes.last == '_'.ord, name.end_with?('_')
p mash.respond_to?(name)
p mash.public_send(name)
p Hashie::Mash.new('得'.encode('Windows-31J') => 1).prefix_method?(name)
strict = Class.new(Hashie::Mash) { include Hashie::Extensions::Mash::StrictKeyAccess }
p((strict.new.public_send(name) rescue $!.class))
p Hashie::Mash.new.respond_to?('台北'.encode('Big5')) # 北 is A5 5F
p Hashie::Mash.new.respond_to?('開'.encode('GBK'))    # E9 5F
