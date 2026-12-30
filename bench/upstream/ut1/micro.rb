# frozen_string_literal: true

# One update of a record per iteration, on the Rails its Gemfile names: BUNDLE_GEMFILE=... ruby micro.rb CASE N
#   plain    title changes; no other column has been read
#   json     title changes after a JSON column of 20 keys was read, as a page does before it saves
#   encrypt  title changes after an encrypted text column was read
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:posts) { |t| t.json :settings; t.text :secret; t.string :title; t.timestamps } }
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
class Post < ActiveRecord::Base
  encrypts :secret
end
name, count = ARGV
id = Post.create!(title: "a", secret: "s" * 40, settings: (1..20).to_h { ["key_#{_1}", "value #{_1}"] }).id
READ = { "plain" => ->(_) {}, "json" => ->(post) { post.settings }, "encrypt" => ->(post) { post.secret } }.fetch(name)
run = ->(i) { post = Post.find(id); READ.(post); post.update!(title: "title #{i}") }
300.times(&run)
GC.start
GC.disable
objects = GC.stat(:total_allocated_objects)
Integer(count).times(&run)
warn "objects #{(GC.stat(:total_allocated_objects) - objects).fdiv([Integer(count), 1].max).round(1)}"
