source "https://rubygems.org"
gem "karafka", path: ENV.fetch("GEM_DIR"), require: true
gem "rails", path: ENV.fetch("RAILS_DIR"), require: true
gem "karafka-testing", ">= 2.6.2", require: false
gem "karafka-web", ">= 1.0.0.rc2", require: false
gem "warning"
