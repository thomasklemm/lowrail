# Allow freezing the inflections twice

On main, booting a second application in the same process raises:

```
FrozenError: can't modify frozen ActiveSupport::Inflector::Inflections::Uncountables
```

Rails freezes the inflections after each boot since #57922, and `Uncountables#freeze` rebuilds its pattern on a frozen object. Test suites that boot several applications, such as [sentry-rails'](https://github.com/getsentry/sentry-ruby/blob/8c16d3ca866cc91a57d63d577b7a60cbf5ca2f3e/sentry-rails/spec/dummy/test_rails_app/config/applications/rails-latest.rb#L13-L16), fail on almost every test.

This makes freezing it again a no-op, as for other Ruby objects. Adding rules after the first boot still raises, as intended in #57922.
