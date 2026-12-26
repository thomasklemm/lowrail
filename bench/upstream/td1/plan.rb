# frozen_string_literal: true

# Run inside an app copy with `bundle exec rails runner PATH APP OUT`: removes
# what earlier TD1 runs wrote, then writes the ids, credentials and tokens the
# driver's route mix needs to OUT (JSON). The same records every run, so A/A
# runs see the same database.
app, out = ARGV.fetch(0), ARGV.fetch(1)
srand(42)
plan = { "app" => app }

case app
when "lobsters"
  Comment.where("comment LIKE 'TD1 comment%'").find_each { |c| Vote.where(comment_id: c.id).delete_all; c.delete }
  users = User.active.where(is_moderator: false, is_admin: false).where("karma >= 0").order(:id).first(8)
  users.each { _1.update!(password: "td1-password", password_confirmation: "td1-password") }
  # One member per client thread, like the ruby-bench mix's single member.
  plan["users"] = users.map(&:email)
  visible = Story.where(is_deleted: false, merged_story_id: nil).order(:id).to_a
  plan["stories"] = visible.map { |s| [s.short_id, s.title_as_slug] }
  plan["vote_stories"] = visible.last(16).map(&:short_id)
  plan["comment_stories"] = visible.first(40).map(&:short_id)
  plan["comments"] = Comment.where(is_deleted: false).order(:id).pluck(:short_id)
  plan["usernames"] = User.active.order(:id).pluck(:username)
  plan["tags"] = Tag.active.order(:id).pluck(:tag)
when "mastodon"
  alice = Account.find_local!("alice")
  Status.where(account_id: Account.local.select(:id)).where("text LIKE 'TD1 post%'").find_each { RemoveStatusService.new.call(_1) }
  app = Doorkeeper::Application.find_by!(superapp: true)
  names = %w[alice bob carol dave erin frank grace heidi]
  plan["tokens"] = names.map do |n|
    account = Account.find_local!(n)
    user = account.user
    # Active members: Mastodon only keeps home feeds of users who signed in
    # recently, and rebuilds a feed with a job that no worker runs here.
    user.update_columns(current_sign_in_at: Time.now.utc, last_sign_in_at: Time.now.utc)
    PrecomputeFeedService.new.call(account)
    Doorkeeper::AccessToken.where(resource_owner_id: user.id, application: app).delete_all
    Doorkeeper::AccessToken.create!(application: app, resource_owner_id: user.id, scopes: "read write follow").token
  end
  plan["usernames"] = Account.local.joins(:user).where(suspended_at: nil).order(:id).pluck(:username)
  plan["account_ids"] = Account.local.joins(:user).order(:id).pluck(:id).map(&:to_s)
  public_statuses = Status.where(reblog_of_id: nil, visibility: :public).order(:id)
  plan["statuses"] = public_statuses.includes(:account).map { |s| [s.account.username, s.id.to_s] }
  plan["fav_statuses"] = public_statuses.last(16).map { _1.id.to_s }
  plan["tags"] = Tag.order(:id).limit(20).pluck(:name)
  RedisConnection.with { |r| r.scan_each(match: "rate_limit:*").to_a.each { r.del(_1) } }
when "discourse"
  RateLimiter.disable
  # One member per client thread replies again and again; a forum would see replies from many users.
  SiteSetting.max_consecutive_replies = 0
  admin = User.find_by!(username: "census0")
  plan["keys"] = %w[census1 census2 census3 census4 census5 census6 census7 census8].map do |name|
    user = User.find_by!(username: name)
    ApiKey.where(user: user, description: "td1").destroy_all
    ApiKey.create!(user: user, created_by: admin, description: "td1").key
  end
  plan["key_users"] = %w[census1 census2 census3 census4 census5 census6 census7 census8]
  Post.where("raw LIKE 'TD1 reply%'").find_each { PostDestroyer.new(admin, _1, force_destroy: true).destroy }
  topics = Topic.where(archetype: "regular", deleted_at: nil, visible: true).where("title LIKE 'Census topic%'").order(:id).to_a
  plan["topics"] = topics.map { [_1.slug, _1.id] }
  plan["reply_topics"] = topics.last(10).map(&:id)
  plan["categories"] = Category.where(read_restricted: false).order(:id).map { [_1.slug, _1.id] }
  plan["usernames"] = User.real.where(active: true).order(:id).pluck(:username)
  plan["search"] = %w[rails ruby postgres coffee garden indexes]
when "loomio"
  Rack::Attack.enabled = false if defined?(Rack::Attack) # as the census's Loomio workload
  require "action_dispatch/testing/test_request"
  user = User.find_by!(email: "ada@census.test")
  user.update_columns(api_key: SecureRandom.hex(16)) if user.api_key.blank?
  group = user.groups.order(:id).first!
  Comment.where(user: user).where("body LIKE 'TD1 comment%'").delete_all
  user.sessions.where(user_agent: "td1").delete_all
  plan["cookies"] = 8.times.map do
    session = user.sessions.create!(user_agent: "td1", ip_address: "127.0.0.1")
    request = ActionDispatch::TestRequest.create
    request.env.merge!(Rails.application.env_config)
    request.cookie_jar.signed[:session_id] = session.id
    request.cookie_jar.to_header.split(";", 2).first
  end
  plan["api_key"] = user.api_key
  plan["group"] = [group.key, group.id]
  plan["discussions"] = group.discussions.order(:id).pluck(:key, :id)
  plan["polls"] = group.polls.order(:id).pluck(:key)
else
  abort "unknown app #{app}"
end
# Mastodon and Discourse push Sidekiq jobs and no worker runs: start each run with empty queues.
if defined?(Sidekiq::Queue)
  require "sidekiq/api"
  Sidekiq::Queue.all.each(&:clear)
  Sidekiq::ScheduledSet.new.clear
end
File.write(out, JSON.pretty_generate(plan))
puts "plan: #{plan.transform_values { _1.is_a?(Array) ? _1.size : _1 }}"
