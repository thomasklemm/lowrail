# Whether dup of an unsaved record that went through Marshal still saves its values with partial inserts. Uses format 7.1, the only one main has.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Base.lease_connection.create_table(:posts) { |t| t.string :title }
class Post < ActiveRecord::Base; end
[true, false].each do |partial|
  ActiveRecord::Marshalling.format_version = 7.1; Post.partial_inserts = partial
  post = Marshal.load(Marshal.dump(Post.new(title: "a"))); copy = post.dup
  puts "partial inserts #{partial}: loaded #{post.changed}, copy #{copy.changed}, saved #{copy.save! && Post.find(copy.id).title.inspect}"
end
