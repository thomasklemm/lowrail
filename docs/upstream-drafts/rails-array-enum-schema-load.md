# Array enums load the schema in the class body with the 8.2 defaults

Draft of a rails/rails issue, 2026-12-30. The script was run as written on 2026-12-30: it fails with the 8.2 defaults and boots with 8.1, a Hash enum or a lambda. Not posted; waits for Thomas's approval of this text. Caused by
rails/rails#54605 (`f4615f2532`), found by the regression hunt of 2026-12-30.

## Title

Reading an array enum's mapping in the class body needs the database with the 8.2 defaults

## Body

### Steps to reproduce

```ruby
require "bundler/inline"

gemfile(true) do
  source "https://rubygems.org"
  gem "rails", github: "rails/rails", branch: "main"
  gem "sqlite3"
end

require "active_record/railtie"
require "tmpdir"

root = Dir.mktmpdir
FileUtils.mkdir_p("#{root}/app/models")
File.write("#{root}/app/models/user.rb", <<~RUBY)
  class User < ActiveRecord::Base
    enum :role, [:member, :admin]
    validates :role, inclusion: { in: roles.keys }
  end
RUBY

ENV["DATABASE_URL"] = "sqlite3::memory:"

class TestApp < Rails::Application
  config.load_defaults 8.2
  config.eager_load = true
  config.secret_key_base = "secret"
  config.logger = Logger.new(nil)
end

TestApp.config.root = root
TestApp.initialize!

puts "booted"
```

### Expected behavior

The app boots without the `users` table, as it does with `config.load_defaults 8.1`.

### Actual behavior

```
Could not find table 'users' (ActiveRecord::StatementInvalid)
```

Since #54605, `User.roles` looks up the column type to choose between names and positions when `enum_array_uses_column_type` is on, so calling it in the class body loads the schema. When the database can't be reached, booting fails with `ActiveRecord::DatabaseConnectionError`.

Only the values depend on the column type. The keys, which this model uses, are the same either way. Declaring the enum with a Hash or passing a lambda to `in:` avoids the failure.

Is this intended? If so, a note in the upgrade guide would help. If not, the mapping could look up the column type only when its values are read.

### System configuration

**Rails version**: main (acf5ef6405)

**Ruby version**: 4.1.0
