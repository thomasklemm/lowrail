# The example of IRT1: a child whose belongs_to counts and touches a readonly column.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:posts) { |t| t.integer :votes_count, default: 0; t.datetime :last_voted_at; t.timestamps }; create_table(:votes) { |t| t.integer :post_id } }
class Post < ActiveRecord::Base; has_many :votes; attr_readonly :last_voted_at; end
class Vote < ActiveRecord::Base; belongs_to :post, counter_cache: true, touch: :last_voted_at; end
post = Post.create!
r = begin; post.votes.create!; "created"; rescue => e; "#{e.class} #{e.message}"; end
puts [r, Vote.count, Post.first.votes_count, Post.first.last_voted_at.class, begin; post.update!(votes_count: 1); :saves; rescue => e; e.class; end].inspect
