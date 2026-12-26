# Lobsters' Story#tags (ordered on the source table, through taggings) preloaded beside taggings: :tag, as
# Story.base does: does each story's tags list come back in the declared order, on 8.1 and on main?
#   ruby lobsters_story_tags.rb sqlite|pg
require "active_record"

if ARGV[0] == "pg"
  ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "lowrail_assoc_repro")
else
  ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
end
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:stories, force: true)
  create_table(:tags, force: true) { |t| t.string :tag; t.boolean :is_media }
  create_table(:taggings, force: true) { |t| t.integer :story_id; t.integer :tag_id }
end

class Tagging < ActiveRecord::Base
  belongs_to :tag
  belongs_to :story
end
class Tag < ActiveRecord::Base; end
class Story < ActiveRecord::Base
  has_many :taggings
  has_many :tags, -> { order("tags.is_media desc, tags.tag") }, through: :taggings
end

r = Random.new(3)
names = %w[ruby rails python video pdf go rust audio]
names.each_with_index { |n, i| Tag.create!(id: i + 1, tag: n, is_media: %w[video pdf audio].include?(n)) }
20.times do |i|
  Story.create!(id: i + 1)
  (1..8).to_a.sample(r.rand(1..4), random: r).each { |t| Tagging.create!(story_id: i + 1, tag_id: t) }
end

expected = Story.order(:id).map { |s| Story.find(s.id).tags.map(&:tag) }
[[:tags], [:tags, { taggings: :tag }], [{ taggings: :tag }, :tags]].each do |list|
  got = Story.order(:id).includes(*list).map { |s| s.tags.map(&:tag) }
  wrong = got.zip(expected).count { |g, e| g != e }
  puts "includes(#{list.inspect}): #{wrong} of #{expected.size} stories with tags in another order than loading them"
end
