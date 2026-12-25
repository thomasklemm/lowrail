# Per-gem settings for compat.rb. Keys: repo, tag, dir (gemspec directory in the
# repository), require (load paths to try), prelude (Ruby run before the require),
# cmd (suite command, run in dir), pre_bundle (run before bundle install), setup (run once before the suite), env, yjit
# (also run a --yjit pass on master).
OVERRIDES = {
  "concurrent-ruby" => { require: "concurrent", cmd: "bundle exec rake compile && bundle exec rspec spec" },
  "nokogiri" => { cmd: "bundle exec rake compile -- --use-system-libraries && bundle exec rake test", yjit: true },
  "json" => { cmd: "bundle exec rake compile && bundle exec rake test", yjit: true },
  "bootsnap" => { cmd: "bundle exec rake compile && bundle exec rake test" },
  "sqlite3" => { cmd: "bundle exec rake compile && bundle exec rake test" },
  "puma" => { serial: true, cmd: "ulimit -n 65536; bundle exec rake compile && bundle exec rake test" },
  "pg" => { serial: true, cmd: "bundle exec rake compile && bundle exec rspec" },
  "trilogy" => { serial: true, dir: "contrib/ruby", cmd: "bundle exec rake compile && bundle exec rake test",
                 env: { "MYSQL_HOST" => "127.0.0.1", "MYSQL_USER" => "root", "MYSQL_PASS" => "",
                        "MYSQL_SOCK" => "/run/mysqld/mysqld.sock" } },
  "mail" => { cmd: "bundle exec rspec" },
  "zeitwerk" => { cmd: "bundle exec minitest" },
  "tzinfo" => { cmd: "for t in ruby_format1 ruby_format2 zoneinfo; do bundle exec ruby -Ilib -Itest test/ts_all_$t.rb || s=1; done; exit ${s:-0}" },
  "importmap-rails" => { prelude: 'require "rails"', require: "importmap-rails" },
  "turbo-rails" => { prelude: 'require "rails"', require: "turbo-rails" },
  "propshaft" => { cmd: "bin/test", prelude: 'require "rails"' },
  "sprockets" => {},
  # Its specs build temporary projects that collide when two Rubies run at once.
  # tapioca depends on bundler, which in the shared bundle path makes other suites' `ruby -rbundler/setup` load it twice.
  "tapioca" => { cmd: "bin/test", serial: true, env: { "BUNDLE_PATH" => "#{Dir.home}/src/compat/bundle-tapioca" } },
  # Its Gemfile uses a sibling rubocop-ast checkout when one exists; ours is unbuilt, so use the released gem.
  "rubocop" => { pre_bundle: "sed -i '/local_ast/d' Gemfile" },
  # The docs site's jekyll groups pull commonmarker 0.21, which can't build on 4.1.
  "chunky_png" => { env: { "BUNDLE_WITHOUT" => "jekyll:jekyll_plugins" } },
  # The benchmark group pulls hiredis 0.6.3, which can't build on 4.1.
  "redis-client" => { env: { "BUNDLE_WITHOUT" => "benchmark" } },
  # The tui group pulls ratatui_ruby 1.5.2: binaries capped below 4.1, source needs a newer rb-sys.
  "sidekiq" => { env: { "BUNDLE_WITHOUT" => "tui" } },
  # Its gemspec pins byebug 11 for development, which can't build on 4.1; dropped on every Ruby.
  "cose" => { pre_bundle: "sed -i '/byebug/d' cose.gemspec" },
  "slack-ruby-client" => { env: { "BUNDLE_WITHOUT" => "lint:development" } },
  # Its lockfile pins stackprof 0.2.27, which uses the removed postponed-job API; 0.2.28 builds.
  "rqrcode_core" => { pre_bundle: "bundle lock --update stackprof" },
  "rqrcode" => { pre_bundle: "bundle lock --update stackprof" },
  # Both development Gemfiles pin byebug ~> 11, which can't build on 4.1; dropped on every Ruby.
  "ferrum" => { pre_bundle: "sed -i '/byebug/d' Gemfile", setup: "mkdir -p /tmp/ferrum", env: { "BROWSER_PATH" => "/home/user/.agent-browser/browsers/chrome-159.0.8154.112/chrome" } },
  "cuprite" => { require: "capybara/cuprite", pre_bundle: "sed -i '/byebug/d' Gemfile", setup: "mkdir -p /tmp/cuprite",
                 env: { "BROWSER_PATH" => "/home/user/.agent-browser/browsers/chrome-159.0.8154.112/chrome" } },
  # rubocop-spellcheck pulls parsanol (rb-sys < 0.9.128, no 4.1 build); the suite doesn't need it.
  "hashie" => { pre_bundle: "sed -i '/rubocop-spellcheck/d' Gemfile && bundle lock" },
  # racc's Gemfile locks rake 13.0.6 (needs ostruct) and its Rakefile needs rdoc; neither is a default gem since 4.0.
  "racc" => { setup: "bundle add ostruct rdoc", cmd: "bundle exec rake compile && bundle exec rake test" },
  # ffi's first compile rebuilds libffi and asks rake to restart.
  "ffi" => { cmd: "bundle exec rake compile; bundle exec rake compile && bundle exec rspec" },
  "cbor" => { repo: "github.com/cabo/cbor-ruby" },
  "lago-expression" => { repo: "github.com/getlago/lago-expression", require: "lago-expression" },
  "globalid" => { prelude: 'require "active_support"' },
  "rack-session" => { require: "rack/session" },
  "rack-test" => { require: "rack/test" },
  "rails-dom-testing" => { require: "rails/dom/testing" },
  "unicode-display_width" => { require: "unicode/display_width" },
  "websocket-driver" => { require: "websocket/driver" },
  "faraday-net_http" => { require: "faraday/net_http" },
  "ruby-progressbar" => { require: "ruby-progressbar" },
  "net-http" => { require: "net/http" },
  "net-protocol" => { require: "net/protocol" },
  "net-imap" => { require: "net/imap" },
  "net-smtp" => { require: "net/smtp" },
  "net-pop" => { require: "net/pop" },
  "io-console" => { require: "io/console" },
}
