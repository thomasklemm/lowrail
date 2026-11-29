# frozen_string_literal: true

require 'hashie'

RSpec.describe Hashie::Mash do
  it 'does not read a suffix from the last byte of a longer character' do
    expect(described_class.new.respond_to?('得点'.encode('Windows-31J'))).to be(false)
  end
end
