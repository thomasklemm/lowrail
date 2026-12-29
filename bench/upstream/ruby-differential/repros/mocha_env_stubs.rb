# Mocha and ENV.stubs: 2.7.1 and 3.1.0 raise Ractor::IsolationError on Ruby 4.1.0 (Bug #22291); 4.0.0 passes. All pass on 4.0.10.
# Usage: MV=4.0.0 ruby mocha_env_stubs.rb
require "bundler/inline"
gemfile(true, quiet: true) { source "https://rubygems.org"; gem "minitest", "~> 5.25"; gem "mocha", ENV.fetch("MV") }
require "minitest/autorun"; require "mocha/minitest"
class T < Minitest::Test
  def test_env = (ENV.stubs(:[]).with("JEV").returns("x"); assert_equal "x", ENV["JEV"])
end
