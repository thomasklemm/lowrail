# pluck or ids on an unsaved record's collection: does the collection still see rows inserted after the save?
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:posts) { |t| t.string :title }; create_table(:revisions) { |t| t.integer :post_id, :user_id } }
class Revision < ActiveRecord::Base; end
class Post < ActiveRecord::Base
  has_many :revisions
  before_save { revisions.public_send(*$read) if $read }
end
puts ActiveRecord.version
{ "no read" => nil, "pluck" => [:pluck, :user_id], "ids" => [:ids] }.each do |name, read|
  $read = read; post = Post.create!(title: "t")
  Revision.create!(post_id: post.id, user_id: 7)
  puts "#{name} in before_save: pluck #{post.revisions.pluck(:user_id)}, to_a #{post.revisions.to_a.size}, size #{post.revisions.size}"
end
$read = nil; post = Post.new(title: "t"); post.revisions.build(user_id: 8)
puts "built record: pluck #{post.revisions.pluck(:user_id)}"
