# Boots a small app. usage: app_boot.rb BODY_FILE_KEY DEFAULTS DB(ok|down) [cache]
require "active_record/railtie"
require "tmpdir"
key, defaults, db, cache = ARGV
BODY = {
  "keys" => "validates :role, inclusion: { in: roles.keys }",
  "lambda" => "validates :role, inclusion: { in: -> { roles.keys } }",
}.fetch(key)
root = Dir.mktmpdir
FileUtils.mkdir_p(["#{root}/app/models", "#{root}/db", "#{root}/config"])
File.write("#{root}/app/models/user.rb", "class User < ActiveRecord::Base\n  enum :role, [:member, :admin]\n  #{BODY}\nend\n")
good = "sqlite3:#{root}/db/good.sqlite3"
if cache
  ActiveRecord::Base.establish_connection(good)
  ActiveRecord::Schema.verbose = false
  ActiveRecord::Schema.define(version: 1) { create_table(:users) { |t| t.string :role } }
  ActiveRecord::Base.schema_cache.dump_to("#{root}/db/schema_cache.yml")
  ActiveRecord::Base.remove_connection
end
ENV["DATABASE_URL"] = db == "ok" ? "sqlite3::memory:" : "sqlite3:/nonexistent/dir/x.sqlite3"
ENV["RAILS_ENV"] = "production"
class TestApp < Rails::Application
  config.eager_load = true
  config.secret_key_base = "secret"
  config.logger = Logger.new(nil)
end
TestApp.config.load_defaults defaults
TestApp.config.active_record.check_schema_cache_dump_version = false if cache == "nocheck"
TestApp.config.root = root
begin
  Dir.chdir(root); TestApp.initialize!
  puts "#{ARGV.join(" ")}: booted"
rescue Exception => e
  puts "#{ARGV.join(" ")}: #{e.class} #{e.message.lines.first}"
end
