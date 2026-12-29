source "https://rubygems.org"
%w[activesupport activemodel activerecord activejob actionview actionpack actionmailer railties].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
gem "minitest", "6.0.6"
gem "minitest-mock", "5.27.0"
gem "minitest-retry", "0.2.3"
gem "json", "3.0.1"
gem "uri", "1.0.3", require: false
gem "prism", "1.9.0"
gem "rexml", "3.4.0", require: false
gem "rack", "3.2.9"
gem "sqlite3", "2.5.0"
gem "nokogiri", "1.19.6"
gem "launchy", "3.0.1"
gem "webmock", "3.25.0"
gem "debug", "1.10.0", require: false
gem "listen", "3.9.0", require: false
gem "bootsnap", "1.27.1", require: false
gem "capybara", "3.40.0"
gem "selenium-webdriver", "4.32.0"
gem "pg", "1.6.3"
gem "resque", "2.7.0", require: false
gem "resque-scheduler", "4.11.0", require: false
gem "queue_classic", "4.0.0", require: false
gem "sneakers", "2.11.0", require: false
gem "backburner", "1.9.2", require: false
gem "addressable", "2.8.7", require: false
gem "amq-protocol", "2.3.2", require: false
gem "base64", "0.3.0", require: false
gem "beaneater", "1.1.3", require: false
gem "bigdecimal", "4.1.2", require: false
gem "builder", "3.3.0", require: false
gem "bunny", "2.23.0", require: false
gem "childprocess", "5.1.0", require: false
gem "concurrent-ruby", "1.3.8", require: false
gem "connection_pool", "3.0.2", require: false
gem "crack", "1.0.0", require: false
gem "crass", "1.0.6", require: false
gem "dante", "0.2.0", require: false
gem "date", "3.4.1", require: false
gem "drb", "2.2.3", require: false
gem "erb", "5.1.1", require: false
gem "erubi", "1.13.1", require: false
gem "et-orbi", "1.2.11", require: false
gem "ffi", "1.17.1", require: false
gem "fugit", "1.11.1", require: false
gem "globalid", "1.4.0", require: false
gem "hashdiff", "1.1.2", require: false
gem "herb", "0.11.0", require: false
gem "i18n", "1.14.8", require: false
gem "io-console", "0.8.1", require: false
gem "irb", "1.15.2", require: false
gem "logger", "1.7.0", require: false
gem "loofah", "2.25.3", require: false
gem "mail", "2.8.1", require: false
gem "matrix", "0.4.2", require: false
gem "mini_mime", "1.1.5", require: false
gem "mini_portile2", "2.8.9", require: false
gem "mono_logger", "1.1.2", require: false
gem "msgpack", "1.7.5", require: false
gem "multi_json", "1.21.2", require: false
gem "mustermann", "3.0.4", require: false
gem "net-imap", "0.5.5", require: false
gem "net-pop", "0.1.2", require: false
gem "net-protocol", "0.2.2", require: false
gem "net-smtp", "0.5.1", require: false
gem "pp", "0.6.2", require: false
gem "prettyprint", "0.2.0", require: false
gem "psych", "5.5.2", require: false
gem "public_suffix", "6.0.1", require: false
gem "raabro", "1.4.0", require: false
gem "racc", "1.8.1", require: false
gem "rack-protection", "4.1.1", require: false
gem "rack-session", "2.1.1", require: false
gem "rack-test", "2.2.0", require: false
gem "rackup", "2.2.1", require: false
gem "ractor-dispatch", "0.3.0", require: false
gem "rails-dom-testing", "2.3.0", require: false
gem "rails-html-sanitizer", "1.7.2", require: false
gem "rake", "13.3.0", require: false
gem "rb-fsevent", "0.11.2", require: false
gem "rb-inotify", "0.11.1", require: false
gem "rbtree", "0.4.7", require: false
gem "rdoc", "6.15.0", require: false
gem "redis", "5.4.1", require: false
gem "redis-client", "0.32.0", require: false
gem "redis-namespace", "1.11.0", require: false
gem "regexp_parser", "2.12.0", require: false
gem "reline", "0.6.1", require: false
gem "rubyzip", "2.4.1", require: false
gem "rufus-scheduler", "3.9.2", require: false
gem "securerandom", "0.4.1", require: false
gem "serverengine", "2.0.7", require: false
gem "sigdump", "0.2.5", require: false
gem "sinatra", "4.1.1", require: false
gem "sorted_set", "1.0.3", require: false
gem "stringio", "3.1.7", require: false
gem "thor", "1.3.2", require: false
gem "tilt", "2.6.1", require: false
gem "timeout", "0.4.3", require: false
gem "tsort", "0.2.0", require: false
gem "tzinfo", "2.0.6", require: false
gem "useragent", "0.16.11", require: false
gem "websocket", "1.2.11", require: false
gem "xpath", "3.2.0", require: false
gem "zeitwerk", "2.7.3", require: false
