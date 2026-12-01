Yes. It happens in an ordinary test suite that never uses Ractors. Ruby marks `ENV` as Ractor-shareable, and on Ruby master setting an instance variable on any shareable object other than a class or module raises, in the main Ractor too ([ruby/ruby@73055acd57](https://github.com/ruby/ruby/commit/73055acd57), [Bug #22291](https://bugs.ruby-lang.org/issues/22291)). Before that change, the check only applied when a non-main Ractor read such an instance variable.

So this plain Minitest test passes on Ruby 4.0 and fails on Ruby master with Mocha's main branch:

```ruby
require "minitest/autorun"
require "mocha/minitest"

class EnvStubTest < Minitest::Test
  def test_stub_env
    ENV.stubs(:[]).with("API_KEY").returns("secret")
    assert_equal "secret", ENV["API_KEY"]
  end
end
```

```
Ractor::IsolationError: can't modify instance variables of a shareable Object
    lib/mocha/object_methods.rb:26:in 'Mocha::ObjectMethods#mocha'
    lib/mocha/object_methods.rb:146:in 'block in Mocha::ObjectMethods#stubs'
```

With this PR it passes on both.
