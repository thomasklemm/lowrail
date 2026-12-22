# frozen_string_literal: true

# script/test_outcomes.rb, the per-test recorder script/rails-main-boot loads into an app's suite through RUBYOPT.
require_relative "test_helper"

class TestOutcomesTest < Minitest::Test
  include LowrailTest

  REPORTER = File.expand_path("../script/test_outcomes.rb", GEM_ROOT)

  def test_minitest_records_every_result_with_its_failure_and_keeps_the_exit_status
    realpath_tmpdir do |dir|
      File.write(File.join(dir, "suite_test.rb"), <<~'RUBY')
        require "minitest/autorun"
        class ATest < Minitest::Test
          def test_pass = assert(true)
          def test_fail = assert_equal(1, 2)
          def test_error = raise(ArgumentError, "bad #{Object.new.inspect}\nsecond line")
          def test_skip = skip("later")
        end
      RUBY
      tests, status = outcomes(dir, "suite_test.rb")
      refute status.success?
      assert_equal({ "ATest#test_pass" => { "result" => "pass" },
        "ATest#test_fail" => { "result" => "fail", "failure" => "Minitest::Assertion: Expected: 1" },
        "ATest#test_error" => { "result" => "error", "failure" => "ArgumentError: bad #<Object:0x?>" },
        "ATest#test_skip" => { "result" => "skip", "failure" => "Minitest::Skip: later" } }, tests)
    end
  end

  def test_rspec_records_every_example_with_its_failure_and_keeps_the_exit_status
    missing_prerequisite "rspec-core not installed" unless system(CLEAN_ENV, RUBY, "-e", 'require "rspec/core"', err: File::NULL)
    realpath_tmpdir do |dir|
      File.write(File.join(dir, "thing_spec.rb"), <<~'RUBY')
        RSpec.describe "thing" do
          it("passes") { true }
          it("errors") { raise KeyError, "nope #{Object.new.inspect}" }
          it("waits") { pending("not yet"); raise "x" }
        end
      RUBY
      tests, status = outcomes(dir, "-S", "rspec", "--options", File::NULL, "thing_spec.rb")
      refute status.success?
      assert_equal({ "./thing_spec.rb[1:1]" => { "result" => "pass" },
        "./thing_spec.rb[1:2]" => { "result" => "fail", "failure" => "KeyError: nope #<Object:0x?>" },
        "./thing_spec.rb[1:3]" => { "result" => "skip", "failure" => "RuntimeError: x" } }, tests)
    end
  end

  private

  def outcomes(dir, *args)
    path = File.join(dir, "outcomes.json")
    out, err, status = ruby(*args, chdir: dir, env: { "RUBYOPT" => "-r#{REPORTER}", "TEST_OUTCOMES" => path })
    # Read as script/rails-main-boot reads them: the merged file, else every process's file.
    files = File.exist?(path) ? [path] : Dir.glob("#{path}.*").grep(/\.\d+\z/)
    refute_empty files, "no outcomes written:\n#{err}\n#{out}"
    [files.map { JSON.parse(File.read(_1)).fetch("tests") }.reduce(:merge), status]
  end
end
