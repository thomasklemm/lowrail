# frozen_string_literal: true

# TD1 data on top of the census seeds, so pages show what a live instance
# shows: full timelines and notification lists (Mastodon, 20 per page) and
# topics with a spread of reply counts up to past one page of 20 posts
# (Discourse). Writes through the apps' own services, seeded.
#   bundle exec rails runner seed_more.rb APP
app = ARGV.fetch(0)
srand(4242)
words = %w[rails ruby postgres census forum coffee garden music books travel code indexes queries puma threads cache]

case app
when "mastodon"
  require "sidekiq/testing"
  Sidekiq::Testing.inline!
  ActionMailer::Base.delivery_method = :test # mention notifications mail inline
  accounts = Account.local.joins(:user).where(suspended_at: nil).order(:id).to_a
  statuses = Status.where(reblog_of_id: nil).order(:id).to_a
  (Status.where("text LIKE 'TD1 seed post%'").count...1200).each do |n|
    account = accounts[n % accounts.size]
    mention = accounts.sample.username
    text = "TD1 seed post #{n} on #{words.sample} and #{words.sample} ##{words.sample} @#{mention} https://example.com/#{n}"
    thread = statuses.sample if n % 3 == 0
    statuses << PostStatusService.new.call(account, text: text, thread: thread, visibility: n % 10 == 3 ? :unlisted : :public)
  end
  statuses.sample(500).each_with_index { |s, i| FavouriteService.new.call(accounts[(i * 7 + 3) % accounts.size], s) rescue nil }
  statuses.sample(200).each_with_index { |s, i| ReblogService.new.call(accounts[(i * 5 + 2) % accounts.size], s) rescue nil }
  puts({ accounts: Account.count, statuses: Status.count, favourites: Favourite.count, notifications: Notification.count }.inspect)
when "discourse"
  RateLimiter.disable
  users = User.real.where(active: true).order(:id).to_a
  topics = Topic.where(archetype: "regular").where("title LIKE 'Census topic%'").order(:id).to_a
  # Reply counts per topic: a long-tailed spread, 2 to 45 posts.
  topics.each_with_index do |topic, t|
    target = [2, 4, 6, 9, 12, 15, 20, 25, 32, 45][t % 10]
    have = topic.posts.count
    (target - have).times do |r|
      PostCreator.create!(users[(t + r) % users.size], topic_id: topic.id, skip_validations: true,
        raw: "Reply #{r} on #{words.sample(12).join(" ")}. **Bold**, `code`, a [link](https://example.com/#{t}/#{r}) and @#{users.sample.username}.")
    end
  end
  Post.where(topic_id: topics.map(&:id)).order(:id).each_with_index do |post, i|
    next unless i % 3 == 0
    liker = users[(i * 7) % users.size]
    PostActionCreator.like(liker, post) unless liker.id == post.user_id
  end
  puts({ users: User.count, topics: Topic.count, posts: Post.count, likes: PostAction.count }.inspect)
else
  abort "unknown app #{app}"
end
